FROM jenkins/jenkins:lts-jdk21

USER root
RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

RUN attempt=1; \
    while [ "$attempt" -le 5 ]; do \
        jenkins-plugin-cli --plugins \
            configuration-as-code \
            ssh-slaves \
            git \
            workflow-aggregator \
            pipeline-stage-view \
        && exit 0; \
        echo "jenkins-plugin-cli attempt ${attempt}/5 failed" >&2; \
        if [ "$attempt" -lt 5 ]; then sleep 30; fi; \
        attempt=$((attempt + 1)); \
    done; \
    exit 1

USER jenkins
RUN git config --global protocol.file.allow always \
    && git config --global --add safe.directory /var/jenkins_home/shared-library
