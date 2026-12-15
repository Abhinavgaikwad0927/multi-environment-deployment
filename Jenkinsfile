
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    parameters {
        choice(
            name: 'TARGET_ENVIRONMENT',
            choices: ['ALL', 'DEV', 'QA', 'PROD'],
            description: 'Application deployment target'
        )

        string(
            name: 'APP_VERSION',
            defaultValue: 'v1.3.0',
            description: 'Application release version',
            trim: true
        )
    }

    environment {
    PATH = "/opt/homebrew/bin:/usr/local/bin:${env.PATH}"

    AWS_REGION = 'ap-south-1'
    AWS_DEFAULT_REGION = 'ap-south-1'

    EXPECTED_AWS_ACCOUNT_ID = '559137157049'
    SSM_BUCKET = 'multi-env-ansible-ssm-559137157049-ap-south-1'

    ECR_REPOSITORY_NAME = 'multi-environment-deployment-app'
    }

    stages {

        stage('Validate Lifecycle Trigger') {
            steps {
                script {
                    def causes = currentBuild.getBuildCauses()

                    echo "Build causes: ${causes.collect { it._class }}"

                    echo "Upstream projects: ${causes.collect { it.upstreamProject }}"

                    if (!causes.any {
                        it.upstreamProject == 'multi-environment-infrastructure'
                    }) {
                        error('Run application deployment through the infrastructure pipeline.')
                    }
                }
            }
        }

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Initialize') {
            steps {
                script {
                    if (!(params.APP_VERSION ==~ /^v[0-9]+\.[0-9]+\.[0-9]+$/)) {
                        error('Invalid APP_VERSION. Expected format: v1.3.0')
                    }

                    env.APP_VERSION = params.APP_VERSION
                    env.TF_INIT_CACHE_DIR = "${pwd()}/.tf-init-cache-${BUILD_NUMBER}" 

                    env.GIT_COMMIT_SHORT = sh(
                        script: 'git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG = "${APP_VERSION}-ci-${BUILD_NUMBER}-${GIT_COMMIT_SHORT}"

                    env.LOCAL_IMAGE = "deployment-app:${IMAGE_TAG}"
                    env.TEST_CONTAINER = "multi-env-ci-${BUILD_NUMBER}"

                    echo "Application version: ${APP_VERSION}"
                    echo "Build number: ${BUILD_NUMBER}"
                    echo "Git commit: ${GIT_COMMIT_SHORT}"
                    echo "Image tag: ${IMAGE_TAG}"
                }
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    docker buildx build \
                      --platform linux/amd64 \
                      --load \
                      --tag "$LOCAL_IMAGE" \
                      ./app
                '''
            }
        }

        stage('Test Application') {
            steps {
                sh '''
                    docker run -d \
                      --name "$TEST_CONTAINER" \
                      -p 127.0.0.1::8080 \
                      -e APP_ENV=DEV \
                      -e APP_VERSION="$APP_VERSION" \
                      -e BUILD_NUMBER="$BUILD_NUMBER" \
                      -e GIT_COMMIT="$GIT_COMMIT_SHORT" \
                      "$LOCAL_IMAGE"

                    TEST_PORT=$(docker port "$TEST_CONTAINER" 8080/tcp | cut -d: -f2)

                    TEST_URL="http://127.0.0.1:$TEST_PORT"

                    for attempt in $(seq 1 15); do
                        if curl -fsS --max-time 3 "$TEST_URL/health"; then
                            break
                        fi
                        sleep 2
                    done

                    bash scripts/smoke-test.sh \
                      "$TEST_URL" DEV "$APP_VERSION"
                '''
            }
        }

        stage('Push Image to ECR') {
            steps {
                withCredentials([
                    string(
                        credentialsId: 'aws_access_key_id',
                        variable: 'AWS_ACCESS_KEY_ID'
                    ),
                    string(
                        credentialsId: 'aws_secret_access_key',
                        variable: 'AWS_SECRET_ACCESS_KEY'
                    )
                ]) {
                    sh '''
                        set +x
                        set -e

                        ECR_REPOSITORY=$(aws ecr describe-repositories \
                          --repository-names "$ECR_REPOSITORY_NAME" \
                          --query 'repositories[0].repositoryUri' \
                          --output text)

                        ECR_REGISTRY="${ECR_REPOSITORY%%/*}"

                        export DOCKER_CONFIG=$(mktemp -d)

                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT

                        aws ecr get-login-password > "$DOCKER_CONFIG/ecr-password"

                        docker login \
                          --username AWS \
                          --password-stdin "$ECR_REGISTRY" \
                          < "$DOCKER_CONFIG/ecr-password"

                        rm -f "$DOCKER_CONFIG/ecr-password"

                        docker tag "$LOCAL_IMAGE" \
                          "$ECR_REPOSITORY:$IMAGE_TAG"

                        docker push "$ECR_REPOSITORY:$IMAGE_TAG"

                        IMAGE_DIGEST=$(aws ecr describe-images \
                          --repository-name "$ECR_REPOSITORY_NAME" \
                          --image-ids imageTag="$IMAGE_TAG" \
                          --query 'imageDetails[0].imageDigest' \
                          --output text)

                        echo "$IMAGE_DIGEST" | grep -Eq '^sha256:[0-9a-f]{64}$'

                        printf '%s\\n' "$IMAGE_DIGEST" > image-digest.txt

                        printf '%s\\n' "$ECR_REPOSITORY@$IMAGE_DIGEST" > image-reference.txt

                        echo "Published image: $ECR_REPOSITORY:$IMAGE_TAG"
                        echo "Image digest: $IMAGE_DIGEST"
                    '''
                }

                archiveArtifacts artifacts: 'image-digest.txt,image-reference.txt',
                                 fingerprint: true
            }
        }
        stage('Prepare Deployment Tools') {
    steps {
        sh '''
            python3 -m venv .venv

            .venv/bin/pip install \
              ansible-core==2.20.5 \
              boto3==1.44.23 \
              botocore==1.44.23

            .venv/bin/ansible-galaxy collection install \
              amazon.aws:10.3.0
        '''
    }
}
stage('Discover DEV Infrastructure') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'DEV']
        }
    }
    steps {
        withCredentials([
            string(
                credentialsId: 'aws_access_key_id',
                variable: 'AWS_ACCESS_KEY_ID'
            ),
            string(
                credentialsId: 'aws_secret_access_key',
                variable: 'AWS_SECRET_ACCESS_KEY'
            )
        ]) {
            sh '''
                set -eu
                set +x

                . .venv/bin/activate

                python scripts/verify-aws-account.py

                bash scripts/terraform-init.sh shared
                bash scripts/terraform-init.sh dev

                mkdir -p ansible/inventories/dev

                python scripts/generate-inventory.py \
                  dev \
                  --ssm-bucket "$SSM_BUCKET" \
                  > ansible/inventories/dev/hosts.tmp

                mv ansible/inventories/dev/hosts.tmp \
                   ansible/inventories/dev/hosts.yml

                ansible-inventory \
                  -i ansible/inventories/dev/hosts.yml \
                  --graph
            '''
        }
    }
}
stage('Deploy to DEV') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'DEV']
        }
    }
    steps {
        withCredentials([
            string(
                credentialsId: 'aws_access_key_id',
                variable: 'AWS_ACCESS_KEY_ID'
            ),
            string(
                credentialsId: 'aws_secret_access_key',
                variable: 'AWS_SECRET_ACCESS_KEY'
            )
        ]) {
            sh '''
                set -eu
                set +x

                . .venv/bin/activate

                IMAGE_DIGEST=$(cat image-digest.txt)

                echo "$IMAGE_DIGEST" | \
                  grep -Eq '^sha256:[0-9a-f]{64}$'

                export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

                ansible-playbook \
                  -i ansible/inventories/dev/hosts.yml \
                  ansible/deploy.yml \
                  -f 1 \
                  -e "image_digest=$IMAGE_DIGEST" \
                  -e "app_version=$APP_VERSION" \
                  -e "build_number=$BUILD_NUMBER" \
                  -e "git_commit=$GIT_COMMIT_SHORT"
            '''
        }
    }
}
stage('Discover QA Infrastructure') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'QA']
        }
    }
    steps {
        withCredentials([
            string(
                credentialsId: 'aws_access_key_id',
                variable: 'AWS_ACCESS_KEY_ID'
            ),
            string(
                credentialsId: 'aws_secret_access_key',
                variable: 'AWS_SECRET_ACCESS_KEY'
            )
        ]) {
            sh '''
                set -eu
                set +x

                . .venv/bin/activate

                python scripts/verify-aws-account.py

                bash scripts/terraform-init.sh shared
                bash scripts/terraform-init.sh qa

                mkdir -p ansible/inventories/qa

                python scripts/generate-inventory.py \
                  qa \
                  --ssm-bucket "$SSM_BUCKET" \
                  > ansible/inventories/qa/hosts.tmp

                mv ansible/inventories/qa/hosts.tmp \
                   ansible/inventories/qa/hosts.yml

                ansible-inventory \
                  -i ansible/inventories/qa/hosts.yml \
                  --graph
            '''
        }
    }
}
stage('Deploy to QA') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'QA']
        }
    }
    steps {
        withCredentials([
            string(
                credentialsId: 'aws_access_key_id',
                variable: 'AWS_ACCESS_KEY_ID'
            ),
            string(
                credentialsId: 'aws_secret_access_key',
                variable: 'AWS_SECRET_ACCESS_KEY'
            )
        ]) {
            sh '''
                set -eu
                set +x

                . .venv/bin/activate

                IMAGE_DIGEST=$(cat image-digest.txt)

                echo "$IMAGE_DIGEST" | \
                  grep -Eq '^sha256:[0-9a-f]{64}$'

                export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

                ansible-playbook \
                  -i ansible/inventories/qa/hosts.yml \
                  ansible/deploy.yml \
                  -f 1 \
                  -e "image_digest=$IMAGE_DIGEST" \
                  -e "app_version=$APP_VERSION" \
                  -e "build_number=$BUILD_NUMBER" \
                  -e "git_commit=$GIT_COMMIT_SHORT"
            '''
        }
    }
}
stage('Production Approval') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'PROD']
        }
    }
    steps {
        script {
            def imageDigest = readFile('image-digest.txt').trim()

            timeout(time: 15, unit: 'MINUTES') {
                input(
                    message: """Approve production deployment?

Application Version: ${APP_VERSION}
Build Number: ${BUILD_NUMBER}
Git Commit: ${GIT_COMMIT_SHORT}
Image Digest: ${imageDigest}
""",
                    ok: 'Deploy to Production',
                    submitter: 'admin'
                )
            }
        }
    }
}
stage('Discover PROD Infrastructure') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'PROD']
        }
    }
    steps {
        withCredentials([
            string(
                credentialsId: 'aws_access_key_id',
                variable: 'AWS_ACCESS_KEY_ID'
            ),
            string(
                credentialsId: 'aws_secret_access_key',
                variable: 'AWS_SECRET_ACCESS_KEY'
            )
        ]) {
            sh '''
                set -eu
                set +x

                . .venv/bin/activate

                python scripts/verify-aws-account.py

                bash scripts/terraform-init.sh shared
                bash scripts/terraform-init.sh prod

                mkdir -p ansible/inventories/prod

                python scripts/generate-inventory.py \
                  prod \
                  --ssm-bucket "$SSM_BUCKET" \
                  > ansible/inventories/prod/hosts.tmp

                mv ansible/inventories/prod/hosts.tmp \
                   ansible/inventories/prod/hosts.yml

                ansible-inventory \
                  -i ansible/inventories/prod/hosts.yml \
                  --graph
            '''
        }
    }
}
stage('Deploy to PROD') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'PROD']
        }
    }
    steps {
        withCredentials([
            string(
                credentialsId: 'aws_access_key_id',
                variable: 'AWS_ACCESS_KEY_ID'
            ),
            string(
                credentialsId: 'aws_secret_access_key',
                variable: 'AWS_SECRET_ACCESS_KEY'
            )
        ]) {
            sh '''
                set -eu
                set +x

                . .venv/bin/activate

                IMAGE_DIGEST=$(cat image-digest.txt)

                echo "$IMAGE_DIGEST" | \
                  grep -Eq '^sha256:[0-9a-f]{64}$'

                export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

                ansible-playbook \
                  -i ansible/inventories/prod/hosts.yml \
                  ansible/deploy.yml \
                  -f 1 \
                  -e "image_digest=$IMAGE_DIGEST" \
                  -e "app_version=$APP_VERSION" \
                  -e "build_number=$BUILD_NUMBER" \
                  -e "git_commit=$GIT_COMMIT_SHORT"
            '''
        }
    }
}
stage('Verify Production') {
    when {
        expression {
            params.TARGET_ENVIRONMENT in ['ALL', 'PROD']
        }
    }
    steps {
        withCredentials([
            string(
                credentialsId: 'aws_access_key_id',
                variable: 'AWS_ACCESS_KEY_ID'
            ),
            string(
                credentialsId: 'aws_secret_access_key',
                variable: 'AWS_SECRET_ACCESS_KEY'
            )
        ]) {
            sh '''
                set -eu
                set +x

                PROD_URL=$(terraform \
                  -chdir=terraform/environments/prod \
                  output -raw application_url)

                TARGET_GROUP_ARN=$(terraform \
                  -chdir=terraform/environments/prod \
                  output -raw target_group_arn)

                aws elbv2 wait target-in-service \
                  --target-group-arn "$TARGET_GROUP_ARN"

                aws elbv2 describe-target-health \
                  --target-group-arn "$TARGET_GROUP_ARN" \
                  --output table

                bash scripts/smoke-test.sh \
                  "$PROD_URL" PROD "$APP_VERSION"

                echo "Production URL: $PROD_URL"
                echo "Production verification completed"
            '''
        }
    }
}

    }

    post {
        always {
            sh '''
                rm -rf ".tf-init-cache-$BUILD_NUMBER"

                if [ -n "$TEST_CONTAINER" ]; then
                    docker rm -f "$TEST_CONTAINER" || true
                fi
            '''
        }

        success {
    echo 'CI/CD pipeline completed successfully.'
    echo "Deployment successful: ${params.TARGET_ENVIRONMENT}"
}

failure {
    echo 'CI/CD pipeline failed.'
    echo 'Review console output before redeployment.'
}

aborted {
    echo 'Pipeline aborted.'
    echo 'Verify the current deployment state.'
}
    }
}
