pipeline {
    agent any

    triggers {
        githubPush()
    }

    environment {
        DOCKER_REPO  = "mustafauc/web-project"
        DOCKER_IMAGE = "mustafauc/web-project:v${env.BUILD_NUMBER}"
    }

    stages {
        stage('Build Application') {
            steps {
                sh '''
                    python3 -m venv .venv
                    . .venv/bin/activate
                    pip install --quiet --upgrade pip
                    pip install --quiet -r requirements.txt selenium
                    python -m py_compile app.py
                    python -c "from app import init_db; init_db()"
                    echo "Build & syntax verification succeeded."
                '''
            }
        }

        stage('Automated Testing (Selenium)') {
            steps {
                sh '''
                    set -e
                    . .venv/bin/activate
                    flask --app app run --host=127.0.0.1 --port=5000 > flask.log 2>&1 &
                    APP_PID=$!
                    trap 'kill $APP_PID 2>/dev/null || true' EXIT

                    for i in $(seq 1 20); do
                        if curl -sf http://127.0.0.1:5000/login >/dev/null; then
                            break
                        fi
                        sleep 1
                    done

                    HEADLESS=1 PAUSE=0 python selenium_tests/run_all.py
                '''
            }
        }

        stage('Docker Image Build & Push') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        set -e
                        docker build -t "${DOCKER_IMAGE}" -t "${DOCKER_REPO}:latest" .
                        echo "${DOCKER_PASS}" | docker login -u "${DOCKER_USER}" --password-stdin
                        docker push "${DOCKER_IMAGE}"
                        docker push "${DOCKER_REPO}:latest"
                    '''
                }
            }
        }

        stage('Server Deployment (Terraform)') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'aws-creds',
                    usernameVariable: 'AWS_ACCESS_KEY_ID',
                    passwordVariable: 'AWS_SECRET_ACCESS_KEY'
                )]) {
                    dir('terraform') {
                        sh '''
                            set -e
                            terraform init -input=false
                            terraform apply -auto-approve -input=false
                            SERVER_IP=$(terraform output -raw server_public_ip)
                            echo "=== Terraform Provisioned Server IP: ${SERVER_IP} ==="
                            printf "[web]\n%s ansible_user=ubuntu ansible_ssh_private_key_file=/var/lib/jenkins/.ssh/id_rsa\n" "${SERVER_IP}" > ../ansible/terraform_hosts
                        '''
                    }
                }
            }
        }

        stage('Server Configuration (Ansible)') {
            steps {
                sh '''
                    set -e
                    export ANSIBLE_HOST_KEY_CHECKING=False
                    echo "Waiting for SSH on Terraform EC2 server..."
                    for i in $(seq 1 18); do
                        if ansible -i ansible/terraform_hosts web -m ping; then
                            break
                        fi
                        sleep 10
                    done
                    ansible-playbook -i ansible/terraform_hosts ansible/configure-server.yml
                '''
            }
        }

        stage('Container Execution') {
            steps {
                sh '''
                    set -e
                    export ANSIBLE_HOST_KEY_CHECKING=False
                    ansible-playbook -i ansible/terraform_hosts ansible/run-container.yml -e "docker_image=${DOCKER_IMAGE}"
                    SERVER_IP=$(awk 'NR==2{print $1}' ansible/terraform_hosts)
                    echo "=== Live Container URL: http://${SERVER_IP} ==="
                '''
            }
        }

        stage('Container Orchestration (Kubernetes)') {
            steps {
                sh '''
                    set -e
                    export ANSIBLE_HOST_KEY_CHECKING=False
                    ansible-playbook -i /etc/ansible/hosts ansible/deploy-automation.yml -e "docker_image=${DOCKER_IMAGE}"
                '''
            }
        }
    }
}
