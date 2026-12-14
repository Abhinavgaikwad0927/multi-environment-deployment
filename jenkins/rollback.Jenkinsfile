
pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        lock(resource: 'multi-env-aws-lifecycle')
        skipDefaultCheckout(true)
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    parameters {
        choice(
            name: 'TARGET_ENV',
            choices: ['dev', 'qa', 'prod'],
            description: 'Select rollback environment'
        )

        string(
            name: 'IMAGE_DIGEST',
            defaultValue: '',
            description: 'Previously successful SHA-256 image digest',
            trim: true
        )

        string(
            name: 'RELEASE_VERSION',
            defaultValue: '',
            description: 'Previous application version',
            trim: true
        )

        string(
            name: 'RELEASE_BUILD',
            defaultValue: '',
            description: 'Original Jenkins build number',
            trim: true
        )

        string(
            name: 'RELEASE_COMMIT',
            defaultValue: '',
            description: 'Original Git commit hash',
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

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Validate Parameters') {
            steps {
                script {
                    if (!(params.TARGET_ENV in ['dev', 'qa', 'prod'])) {
                        error('Invalid target environment')
                    }

                    if (!(params.IMAGE_DIGEST ==~ /^sha256:[a-f0-9]{64}$/)) {
                        error('Invalid image digest')
                    }

                    if (!(params.RELEASE_VERSION ==~ /^v[0-9]+\.[0-9]+\.[0-9]+$/)) {
                        error('Invalid release version')
                    }

                    if (!(params.RELEASE_BUILD ==~ /^[0-9]+$/)) {
                        error('Invalid original build number')
                    }

                    if (!(params.RELEASE_COMMIT ==~ /^[a-f0-9]{7,40}$/)) {
                        error('Invalid Git commit')
                    }

                    echo "Environment: ${params.TARGET_ENV}"
                    echo "Version: ${params.RELEASE_VERSION}"
                    echo "Original Build: ${params.RELEASE_BUILD}"
                    echo "Original Commit: ${params.RELEASE_COMMIT}"
                    echo "Image Digest: ${params.IMAGE_DIGEST}"
                }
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

        stage('Validate Rollback Image') {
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

                        IMAGE_TAG="${RELEASE_VERSION}-ci-${RELEASE_BUILD}-${RELEASE_COMMIT}"

                        ACTUAL_DIGEST=$(aws ecr describe-images \
                          --repository-name "$ECR_REPOSITORY_NAME" \
                          --image-ids "imageTag=$IMAGE_TAG" \
                          --query 'imageDetails[0].imageDigest' \
                          --output text)

                        if [ "$ACTUAL_DIGEST" != "$IMAGE_DIGEST" ]; then
                            echo "ERROR: Release metadata and digest do not match"
                            exit 1
                        fi

                        echo "Rollback image validated successfully"
                    '''
                }
            }
        }

        stage('Production Rollback Approval') {
            when {
                expression {
                    params.TARGET_ENV == 'prod'
                }
            }

            steps {
                script {
                    timeout(time: 15, unit: 'MINUTES') {
                        input(
                            message: """Approve production rollback?

Environment: ${params.TARGET_ENV}
Version: ${params.RELEASE_VERSION}
Original Build: ${params.RELEASE_BUILD}
Original Commit: ${params.RELEASE_COMMIT}
Image Digest: ${params.IMAGE_DIGEST}
""",
                            ok: 'Approve Rollback',
                            submitter: 'admin'
                        )
                    }
                }
            }
        }

        stage('Execute Rollback') {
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

                        bash scripts/rollback.sh \
                          "$TARGET_ENV" \
                          "$IMAGE_DIGEST" \
                          "$RELEASE_VERSION" \
                          "$RELEASE_BUILD" \
                          "$RELEASE_COMMIT"
                    '''
                }
            }
        }
    }

    post {
        success {
            echo 'Rollback completed successfully.'
            echo "Environment: ${params.TARGET_ENV}"
            echo "Restored Version: ${params.RELEASE_VERSION}"
        }

        failure {
            echo 'Rollback pipeline failed.'
            echo 'Review console output and verify application state.'
        }

        aborted {
            echo 'Rollback pipeline aborted.'
            echo 'Verify the current deployment state.'
        }
    }
}
