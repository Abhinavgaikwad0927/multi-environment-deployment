
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        PATH = "/opt/homebrew/bin:/usr/local/bin:${env.PATH}"
        AWS_DEFAULT_REGION = 'ap-south-1'
        ECR_REPOSITORY_NAME = 'multi-environment-deployment-app'
        APP_VERSION = 'v1.0.0'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Initialize') {
            steps {
                script {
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
    }

    post {
        always {
            sh '''
                if [ -n "$TEST_CONTAINER" ]; then
                    docker rm -f "$TEST_CONTAINER" || true
                fi
            '''
        }

        success {
            echo 'CI pipeline completed successfully.'
        }

        failure {
            echo 'CI pipeline failed. Review the console output.'
        }
    }
}
