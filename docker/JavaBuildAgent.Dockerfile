FROM eclipse-temurin:21-jdk-jammy

ARG AGENT_PASSWORD=jenkins-demo
ENV JAVA_HOME=/opt/java/openjdk
ENV PATH="${JAVA_HOME}/bin:${PATH}"
RUN apt-get update \
    && apt-get install -y --no-install-recommends openssh-server maven git \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/sshd /home/jenkins/agent \
    && sed -ri 's/^#?PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
    && sed -ri 's/^#?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config \
    && useradd --create-home --shell /bin/bash jenkins \
    && echo "jenkins:${AGENT_PASSWORD}" | chpasswd \
    && chown -R jenkins:jenkins /home/jenkins \
    && ln -sf "${JAVA_HOME}/bin/java" /usr/bin/java

EXPOSE 22
CMD ["/usr/sbin/sshd", "-D", "-e"]
