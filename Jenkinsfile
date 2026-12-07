
pipeline {

    agent any

    environment {
        JAVA_HOME = '/usr/lib/jvm/java-21-amazon-corretto.x86_64'
        PATH = "/usr/lib/jvm/java-21-amazon-corretto.x86_64/bin:${env.PATH}"

        EKS_CLUSTER = 'springboot-eks-cluster'
        NAMESPACE = 'microservices'
        AWS_REGION = 'us-east-1'
        ECR_REGISTRY = '078038151471.dkr.ecr.us-east-1.amazonaws.com'

        SERVICES = 'user-service,product-service,order-service'
        IMAGE_TAG = "${BUILD_NUMBER}"
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Verify Environment') {
            steps {
                sh '''
                    echo "===== JAVA ====="
                    echo "JAVA_HOME=$JAVA_HOME"
                    which java
                    java -version

                    echo "===== MAVEN ====="
                    which mvn
                    mvn -version

                    echo "===== DOCKER ====="
                    docker --version

                    echo "===== AWS CLI ====="
                    aws --version

                    echo "===== AWS IDENTITY ====="
                    aws sts get-caller-identity
                '''
            }
        }

        stage('Build & Test') {
            steps {
                script {
                    env.SERVICES.split(',').each { svc ->
                        dir("services/${svc}") {
                            sh '''
                                echo "Building ${PWD}"
                                mvn clean verify
                            '''
                        }
                    }
                }
            }
        }

        stage('Docker Build & Push') {
            steps {
                sh '''
                    set -e

                    aws ecr get-login-password \
                        --region ${AWS_REGION} | \
                    docker login \
                        --username AWS \
                        --password-stdin ${ECR_REGISTRY}
                '''

                script {
                    env.SERVICES.split(',').each { svc ->
                        sh """
                            set -e

                            echo "Building Docker image: ${svc}"

                            docker build \
                                -t ${svc}:${IMAGE_TAG} \
                                services/${svc}

                            docker tag \
                                ${svc}:${IMAGE_TAG} \
                                ${ECR_REGISTRY}/${svc}:${IMAGE_TAG}

                            docker push \
                                ${ECR_REGISTRY}/${svc}:${IMAGE_TAG}
                        """
                    }
                }
            }
        }

        stage('Deploy to EKS') {
            steps {
                sh '''
                    set -e

                    echo "===== CONNECTING TO EKS ====="

                    aws eks update-kubeconfig \
                        --region ${AWS_REGION} \
                        --name ${EKS_CLUSTER}

                    echo "===== EKS NODES ====="
                    kubectl get nodes

                    echo "===== CHECK NAMESPACE ====="
                    kubectl get namespace ${NAMESPACE}
                '''

                script {
                    env.SERVICES.split(',').each { svc ->
                        sh """
                            set -e

                            echo "Deploying ${svc}..."

                            cp kubernetes/base/${svc}/deployment.yaml \
                                /tmp/${svc}-deployment.yaml

                            sed -i "s|<ECR_REPO_URI>|${ECR_REGISTRY}/${svc}|g" \
                                /tmp/${svc}-deployment.yaml

                            sed -i "s|<IMAGE_TAG>|${IMAGE_TAG}|g" \
                                /tmp/${svc}-deployment.yaml

                            kubectl apply -n ${NAMESPACE} \
                                -f kubernetes/base/${svc}/configmap.yaml

                            kubectl apply -n ${NAMESPACE} \
                                -f kubernetes/base/${svc}/secret.yaml

                            kubectl apply -n ${NAMESPACE} \
                                -f kubernetes/base/${svc}/serviceaccount.yaml

                            kubectl apply -n ${NAMESPACE} \
                                -f /tmp/${svc}-deployment.yaml

                            kubectl apply -n ${NAMESPACE} \
                                -f kubernetes/base/${svc}/service.yaml

                            kubectl rollout status deployment/${svc} \
                                -n ${NAMESPACE} \
                                --timeout=300s
                        """
                    }
                }
            }
        }

        stage('Smoke Test') {
            steps {
                sh '''
                    set -e

                    echo "===== PODS ====="
                    kubectl get pods -n ${NAMESPACE}

                    echo "===== SERVICES ====="
                    kubectl get svc -n ${NAMESPACE}

                    echo "===== DEPLOYMENTS ====="
                    kubectl get deployments -n ${NAMESPACE}
                '''
            }
        }
    }

    post {
        always {
            cleanWs()
        }

        success {
            echo 'Pipeline completed successfully.'
        }

        failure {
            echo 'Pipeline failed. Check the stage logs.'
        }
    }
}

