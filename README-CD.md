# Project 7 - Continuous Deployment

## Part 1 - Script a Refresh

### EC2 Instance Details

I created a new EC2 instance in AWS Academy Learner Lab using the following configuration:

| Setting | Value |
| --- | --- |
| Instance name | Project7-CD |
| Operating system | Ubuntu Server 24.04 LTS |
| Architecture | x86_64 |
| Instance type | t2.medium |
| CPU | 2 vCPUs |
| RAM | 4 GiB |
| Storage | 30 GiB (gp3) |
| Elastic IP | 100.63.21.56 |
| Key pair | vockey |
| Security group | Project7-CD-SG |

I assigned an Elastic IP to the instance to keep the same public IP address when the instance is stopped and started again.

![EC2 instance](images/project7/01-ec2-instance.png)

This screenshot shows the EC2 instance running with its assigned Elastic IP.

### Security Group Configuration

I configured the following inbound rules:

| Port | Source | Purpose |
| --- | --- | --- |
| 22 | 130.108.104.12/32 | SSH from my current IP |
| 22 | 130.108.0.0/16 | SSH from Wright State |
| 80 | 0.0.0.0/0 | Public access to the website |
| 9000 | 130.108.104.12/32 | Webhook testing |
| 9000 | 9.234.106.48/28 | GitHub webhooks |
| 9000 | 9.234.98.160/28 | GitHub webhooks |
| 9000 | 9.234.98.176/28 | GitHub webhooks |
| 9000 | 192.30.252.0/22 | GitHub webhooks |
| 9000 | 185.199.108.0/22 | GitHub webhooks |
| 9000 | 140.82.112.0/20 | GitHub webhooks |
| 9000 | 143.55.64.0/20 | GitHub webhooks |

I obtained the GitHub IP ranges from https://api.github.com/meta using the hooks section.

Port 22 is restricted to my current IP and the Wright State network for security reasons. Port 80 is open to everyone because the website needs to be publicly accessible. Port 9000 is restricted to GitHub webhook IP ranges and my current IP for testing.

![Security group](images/project7/02-security-group.png)

This screenshot shows all the inbound rules configured for the instance.

### Docker Setup

After connecting to my EC2 instance through SSH, I updated the package list and installed Docker:

```bash
sudo apt update
sudo apt install -y docker.io
```

The installation also included dependencies such as containerd and runc.

I enabled Docker to start automatically and added my user to the Docker group to run Docker commands without sudo.

```bash
sudo systemctl enable --now docker
sudo usermod -aG docker ubuntu
newgrp docker
```

I used the following commands to verify the installation:

```bash
docker --version
docker ps
systemctl is-enabled docker
systemctl is-active docker
```

![Docker installation](images/project7/03-docker-installation.png)

This screenshot shows that Docker is installed, active, enabled and can be used without sudo.

### Testing on the EC2 Instance

I pulled the latest image from my DockerHub repository, which was created during Project 6.

```bash
docker pull ignaciooga/ceg3120-site:latest
```

Then I started a container using this image:

```bash
docker run -d --name project7-site -p 80:80 ignaciooga/ceg3120-site:latest
```

The `-it` flags allow interactive use of a container through a terminal. The `-d` flag runs the container in detached mode.

I recommend using detached mode after testing because the website needs to continue running without keeping a terminal open.

![Running container](images/project7/04-docker-container.png)

The output of `docker ps` shows that the container is running and port 80 is mapped correctly.

I opened the following address in my browser to check that the website was working:

http://100.63.21.56

![Website](images/project7/05-website.png)

The website was successfully accessible from my browser.

### Scripting Container Application Refresh

I created a Bash script called `refresh.sh` to automate the process of updating the running container.

[Link to refresh.sh](deployment/refresh.sh)

The script performs three main tasks:

- Stops and removes the previous container if it exists.
- Pulls the latest image from DockerHub.
- Starts a new container in detached mode with a restart policy.

I made the script executable using:

```bash
chmod +x refresh.sh
```

I also checked the script syntax using:

```bash
bash -n refresh.sh
```

To test the script, I used the following commands:

```bash
docker ps
./refresh.sh
docker ps
```

![Before refresh](images/project7/06-refresh-before.png)

The original container ID was `4f920152d117`.

![After refresh](images/project7/07-refresh-after.png)

After executing the script, the new container ID was `d96698531b2d`. This confirms that the previous container was successfully replaced.

### Restart Policy

I used the `unless-stopped` restart policy so that the container can start automatically after a server reboot, unless it was manually stopped.

I verified the configuration using:

```bash
docker inspect --format '{{.HostConfig.RestartPolicy.Name}}' project7-site
systemctl is-enabled docker
```

![Restart policy](images/project7/08-restart-policy.png)

The output confirms that the restart policy is set to `unless-stopped` and Docker is enabled at startup.

The actual reboot test is still pending.