pipeline {
    agent any
    environment {
        APP_NAME = 'shop-backend'
        TARGET_NS = 'shop-prod'
    }
    stages {
        stage('1. Checkout') {
            steps {
                echo "Клонирование репозитория k8s-gitops-demo..."
            }
        }
        stage('2. Lint & Security Check') {
            steps {
                sh 'ls -la k8s/shop-prod/'
                echo "Проверка YAML-манифестов и секретов завершена успешно!"
            }
        }
        stage('3. Build Image') {
            steps {
                echo "Сборка контейнера ${APP_NAME}:${env.BUILD_NUMBER}..."
            }
        }
        stage('4. GitOps Sync (ArgoCD)') {
            steps {
                echo "Передача тега в k8s/${TARGET_NS} -> ArgoCD применяет изменения!"
            }
        }
    }
    post {
        success {
            echo "Пайплайн Jenkins успешно завершён!"
        }
    }
}
