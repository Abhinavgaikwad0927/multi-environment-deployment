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
            name: 'ACTION',
            choices: ['STATUS', 'DEPLOY', 'DESTROY'],
            description: 'Infrastructure lifecycle operation'
        )

        choice(
            name: 'TARGET_ENVIRONMENT',
            choices: ['ALL'],
            description: 'Manage all application environments'
        )

        string(
            name: 'APP_VERSION',
            defaultValue: 'v1.3.0',
            trim: true,
            description: 'Application release version'
        )

        booleanParam(
            name: 'ENABLE_MONITORING',
            defaultValue: true,
            description: 'Provision and configure monitoring'
        )

        string(
            name: 'DESTROY_CONFIRMATION',
            defaultValue: '',
            trim: true,
            description: 'Type DESTROY to authorize destruction'
        )
    }

    environment {
        PATH = "/opt/homebrew/bin:/usr/local/bin:${env.PATH}"

        AWS_REGION = 'ap-south-1'
        AWS_DEFAULT_REGION = 'ap-south-1'

        EXPECTED_AWS_ACCOUNT_ID = '559137157049'
        SSM_BUCKET = 'multi-env-ansible-ssm-559137157049-ap-south-1'

        AWS_ACCESS_KEY_ID = credentials('aws_access_key_id')
        AWS_SECRET_ACCESS_KEY = credentials('aws_secret_access_key')

        OBJC_DISABLE_INITIALIZE_FORK_SAFETY = 'YES'
        TF_IN_AUTOMATION = 'true'
        TF_INPUT = 'false'
        AWS_PAGER = ''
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
                    if (params.ACTION == 'DEPLOY' &&
                        !(params.APP_VERSION ==~ /^v[0-9]+\.[0-9]+\.[0-9]+$/)) {
                        error('Invalid application version')
                    }

                    if (params.ACTION == 'DESTROY' &&
                        params.DESTROY_CONFIRMATION != 'DESTROY') {
                        error('Destruction confirmation is required')
                    }

                    echo "Action: ${params.ACTION}"
                    echo "Environment: ${params.TARGET_ENVIRONMENT}"
                }
            }
        }

        stage('Preflight Checks') {
            steps {
                sh '''
                    set -eu
                    set +x

                    python3 scripts/verify-aws-account.py

                    terraform version
                    aws --version
                    jq --version

                    for target in dev qa prod monitoring; do
                        test -r "$HOME/.multi-env-config/$target.tfvars"
                    done

                    bash -n scripts/infrastructure-lifecycle.sh
                '''
            }
        }

        stage('Prepare Ansible') {
            when {
                expression { params.ACTION == 'DEPLOY' }
            }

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

        stage('Infrastructure Status') {
            when {
                expression { params.ACTION == 'STATUS' }
            }

            steps {
                sh '''
                    for target in dev qa prod monitoring; do
                        bash scripts/infrastructure-lifecycle.sh \
                            STATUS "$target" || exit 1
                    done
                '''
            }
        }

        stage('Provision Application Infrastructure') {
            when {
                expression { params.ACTION == 'DEPLOY' }
            }

            steps {
                script {
                    timeout(time: 15, unit: 'MINUTES') {
                        input(
                            message: 'Approve AWS infrastructure provisioning and associated costs?',
                            ok: 'Provision',
                            submitter: 'admin'
                        )
                    }
                }

                sh '''
                    for target in dev qa prod; do
                        bash scripts/infrastructure-lifecycle.sh \
                            DEPLOY "$target" || exit 1
                    done
                '''
            }
        }

        stage('Configure Application Servers') {
            when {
                expression { params.ACTION == 'DEPLOY' }
            }

            steps {
                sh '''
                    . .venv/bin/activate

                    for target in dev qa prod; do
                        bash scripts/infrastructure-lifecycle.sh \
                            CONFIGURE "$target" || exit 1
                    done
                '''
            }
        }

        stage('Application CI/CD') {
            when {
                expression { params.ACTION == 'DEPLOY' }
            }

            steps {
                build job: 'multi-environment-deployment',
                    parameters: [
                        string(
                            name: 'APP_VERSION',
                            value: params.APP_VERSION
                        )
                    ],
                    wait: true,
                    propagate: true
            }
        }

        stage('Provision Monitoring') {
            when {
                expression {
                    params.ACTION == 'DEPLOY' &&
                    params.ENABLE_MONITORING
                }
            }

            steps {
                sh '''
                    . .venv/bin/activate

                    bash scripts/infrastructure-lifecycle.sh \
                        DEPLOY monitoring

                    bash scripts/infrastructure-lifecycle.sh \
                        CONFIGURE monitoring
                '''
            }
        }

        stage('Deploy Monitoring Stack') {
            when {
                expression {
                    params.ACTION == 'DEPLOY' &&
                    params.ENABLE_MONITORING
                }
            }

            steps {
                withCredentials([
                    string(
                        credentialsId: 'grafana_admin_password',
                        variable: 'GRAFANA_ADMIN_PASSWORD'
                    )
                ]) {
                sh '''
                    set +x
                    . .venv/bin/activate

                    for target in dev qa prod; do
                        bash scripts/infrastructure-lifecycle.sh \
                            MONITOR "$target" || exit 1
                    done

                    bash scripts/infrastructure-lifecycle.sh \
                        MONITOR monitoring
                '''
                }
            }
        }

        stage('Display Application URLs') {
            when {
                expression { params.ACTION == 'DEPLOY' }
            }
            steps {
                echo "Application version: ${params.APP_VERSION}"

                sh '''
                    set -eu

                    echo "APPLICATION DEPLOYMENT SUCCESSFUL"

                    for target in dev qa prod; do
                        bash scripts/infrastructure-lifecycle.sh \
                            URLS "$target"
                    done
                '''
            }
        }

        stage('Display Monitoring URLs') {
            when {
                expression {
                    params.ACTION == 'DEPLOY' &&
                    params.ENABLE_MONITORING
                }
            }
            steps {
                sh '''
                    bash scripts/infrastructure-lifecycle.sh \
                        URLS monitoring
                '''
            }
        }

        stage('Destroy Infrastructure') {
            when {
                expression { params.ACTION == 'DESTROY' }
            }

            steps {
                script {
                    for (target in ['monitoring', 'prod', 'qa', 'dev']) {

                        sh """
                            bash scripts/infrastructure-lifecycle.sh \
                                DESTROY_PLAN ${target}
                        """

                        timeout(time: 15, unit: 'MINUTES') {
                            input(
                                message: "Review the Terraform plan. Destroy ${target.toUpperCase()} infrastructure?",
                                ok: "Destroy ${target.toUpperCase()}",
                                submitter: 'admin'
                            )
                        }

                        sh """
                            bash scripts/infrastructure-lifecycle.sh \
                                DESTROY_APPLY ${target}
                        """
                    }
                }
            }
        }
    }

    post {
        always {
            sh '''
                for target in dev qa prod monitoring; do
                    rm -f "terraform/environments/$target/lifecycle-destroy.tfplan"
                done
            '''
        }

        success {
            echo "Lifecycle action ${params.ACTION} completed successfully."
        }

        failure {
            echo 'Lifecycle operation failed. Review the console and current Terraform state.'
        }

        aborted {
            echo 'Lifecycle operation aborted. Previously completed stages are not automatically reversed.'
        }
    }
}
