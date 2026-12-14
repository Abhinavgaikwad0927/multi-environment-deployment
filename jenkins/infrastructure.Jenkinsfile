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
            choices: ['ALL', 'DEV', 'QA', 'PROD', 'MONITORING'],
            description: 'Select the infrastructure environment'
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

                    env.APP_TARGETS =
                        params.TARGET_ENVIRONMENT == 'ALL' ?
                        'dev qa prod' :
                        params.TARGET_ENVIRONMENT == 'MONITORING' ?
                        '' :
                        params.TARGET_ENVIRONMENT.toLowerCase()

                    env.STATUS_TARGETS =
                        params.TARGET_ENVIRONMENT == 'ALL' ?
                        'dev qa prod monitoring' :
                        params.TARGET_ENVIRONMENT.toLowerCase()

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
                expression { params.ACTION != 'STATUS' }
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
                    for target in $STATUS_TARGETS; do
                        bash scripts/infrastructure-lifecycle.sh \
                            STATUS "$target" || exit 1
                    done
                '''
            }
        }

        stage('Provision Application Infrastructure') {
            when {
                expression { params.ACTION == 'DEPLOY' &&
                    params.TARGET_ENVIRONMENT != 'MONITORING' }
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
                    for target in $APP_TARGETS; do
                        bash scripts/infrastructure-lifecycle.sh \
                            DEPLOY "$target" || exit 1
                    done
                '''
            }
        }

        stage('Configure Application Servers') {
            when {
                expression { params.ACTION == 'DEPLOY' &&
                    params.TARGET_ENVIRONMENT != 'MONITORING' }
            }

            steps {
                sh '''
                    . .venv/bin/activate

                    for target in $APP_TARGETS; do
                        bash scripts/infrastructure-lifecycle.sh \
                            CONFIGURE "$target" || exit 1
                    done
                '''
            }
        }

        stage('Application CI/CD') {
            when {
                expression { params.ACTION == 'DEPLOY' &&
                    params.TARGET_ENVIRONMENT != 'MONITORING' }
            }

            steps {
                build job: 'multi-environment-deployment',
                    parameters: [
                        string(
                            name: 'APP_VERSION',
                            value: params.APP_VERSION
                        ),
                        string(
                            name: 'TARGET_ENVIRONMENT',
                            value: params.TARGET_ENVIRONMENT
                        )
                    ],
                    wait: true,
                    propagate: true
            }
        }

        stage('Discover Monitoring Status') {
            when {
                expression { params.ACTION != 'STATUS' }
            }
            steps {
                script {
                    env.MONITORING_ACTIVE = sh(
                        script: 'bash scripts/active-environments.sh monitoring',
                        returnStdout: true
                    ).trim() == 'monitoring' ? 'true' : 'false'
                }
            }
        }

        stage('Provision Monitoring') {
            when {
                expression {
                    params.ACTION == 'DEPLOY' &&
                    (params.ENABLE_MONITORING ||
                     params.TARGET_ENVIRONMENT == 'MONITORING' ||
                     env.MONITORING_ACTIVE == 'true')
                }
            }

            steps {
                script {
                    if (env.MONITORING_ACTIVE != 'true') {
                        timeout(time: 15, unit: 'MINUTES') {
                            input(
                                message: 'Approve monitoring infrastructure costs?',
                                ok: 'Provision Monitoring',
                                submitter: 'admin'
                            )
                        }
                    }
                }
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
                    (params.ENABLE_MONITORING ||
                     params.TARGET_ENVIRONMENT == 'MONITORING' ||
                     env.MONITORING_ACTIVE == 'true')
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

                    ACTIVE=$(bash scripts/active-environments.sh applications)

                    for target in $ACTIVE; do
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
                expression { params.ACTION == 'DEPLOY' &&
                    params.TARGET_ENVIRONMENT != 'MONITORING' }
            }
            steps {
                echo "Application version: ${params.APP_VERSION}"

                sh '''
                    set -eu

                    echo "APPLICATION DEPLOYMENT SUCCESSFUL"

                    for target in $APP_TARGETS; do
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
                    (params.ENABLE_MONITORING ||
                     params.TARGET_ENVIRONMENT == 'MONITORING' ||
                     env.MONITORING_ACTIVE == 'true')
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
                    def targets = params.TARGET_ENVIRONMENT == 'ALL' ?
                        ['monitoring', 'prod', 'qa', 'dev'] :
                        [params.TARGET_ENVIRONMENT.toLowerCase()]

                    for (target in targets) {

                        def mode = target == 'monitoring' ?
                            'monitoring' : 'applications'

                        def active = sh(
                            script: "bash scripts/active-environments.sh ${mode}",
                            returnStdout: true
                        ).trim().tokenize()

                        if (!active.contains(target)) {
                            echo "Skipping ${target}: no managed resources"
                            continue
                        }

                        if (params.TARGET_ENVIRONMENT != 'ALL' &&
                            target != 'monitoring' &&
                            env.MONITORING_ACTIVE == 'true') {

                            timeout(time: 15, unit: 'MINUTES') {
                                input(
                                    message: "Approve detaching monitoring from ${target} before destruction?",
                                    ok: 'Detach Monitoring',
                                    submitter: 'admin'
                                )
                            }

                            withCredentials([
                                string(
                                    credentialsId: 'grafana_admin_password',
                                    variable: 'GRAFANA_ADMIN_PASSWORD'
                                )
                            ]) {
                                sh """
                                    set +x
                                    . .venv/bin/activate

                                    bash scripts/infrastructure-lifecycle.sh \\
                                        DEPLOY monitoring ${target}

                                    bash scripts/infrastructure-lifecycle.sh \\
                                        MONITOR monitoring ${target}
                                """
                            }
                        }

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
