pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        timeout(time: 15, unit: 'MINUTES')
    }

    environment {
        IMAGE = "portafolio-app:ci-${BUILD_NUMBER}"
    }

    stages {
        stage('Build') {
            steps {
                sh 'docker build -t "$IMAGE" .'
            }
        }

        stage('Test') {
            steps {
                sh 'docker run --rm "$IMAGE" python -m unittest -v'
            }
        }

        stage('Analyze') {
            steps {
                sh '''
                    docker run --rm "$IMAGE" python -c \
                    "import ast; from pathlib import Path; \
                    [ast.parse(p.read_text()) for p in Path('.').glob('*.py')]; \
                    print('Sintaxis Python correcta')"
                '''
            }
        }

        
        stage('Dependency-Check') {
            steps {
                sh 'sh ci/revision-seguridad.sh dependencias'
            }
            post {
                always {
                    archiveArtifacts artifacts: 'reports/dependency-check-ci/*', allowEmptyArchive: true, fingerprint: true
                }
            }
        }
        stage('SonarQube') {
            steps {
                withCredentials([string(credentialsId: 'sonarqube-ci-token', variable: 'SONAR_TOKEN')]) {
                    sh 'sh ci/revision-seguridad.sh sonar'
                }
            }
            post {
                always {
                    archiveArtifacts artifacts: 'reports/sonar-ci/report-task.txt', allowEmptyArchive: true, fingerprint: true
                }
            }
        }
        stage('Generate Documentation') {
            steps {
                sh 'doxygen Doxyfile'
            }
        }
        stage('Version Control') {
            steps {
                sh '''
                    git add docs/html
                    if ! git diff --cached --quiet; then
                        git -c user.name="Jenkins"                             -c user.email="jenkins@localhost"                             commit -m "docs: genera documentación build ${BUILD_NUMBER}"
                    fi
                    git rev-parse HEAD > docs/documentation-commit.txt
                '''
                archiveArtifacts artifacts: 'docs/**', fingerprint: true
            }
        }
        stage('Deploy') {
            steps {
                sh '''
                    if docker container inspect portafolio-ci >/dev/null 2>&1; then
                        docker rm -f portafolio-ci
                    fi

                    docker run -d \
                      --name portafolio-ci \
                      --restart=unless-stopped \
                      -p 127.0.0.1:5003:5000 \
                      "$IMAGE"
                '''

                retry(5) {
                    sleep(time: 2, unit: 'SECONDS')
                    sh '''
                        docker exec portafolio-ci python -c \
                        'import json, urllib.request; response = urllib.request.urlopen("http://127.0.0.1:5000/", timeout=5); assert response.status == 200; assert json.load(response)["status"] == "ok"; print("Despliegue verificado: HTTP 200 y estado ok")'
                    '''
                }
            }
        }
        stage('ZAP pasivo') {
            steps {
                sh 'sh ci/zap-pasivo.sh'
            }
            post {
                always {
                    archiveArtifacts artifacts: 'reports/zap-ci/*', allowEmptyArchive: true, fingerprint: true
                }
            }
        }
    }
}
