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


### Reboot Test

I restarted the EC2 instance using:

```bash
sudo reboot
```

After reconnecting through SSH, I checked that Docker and the container started automatically.

```bash
uptime
docker ps
systemctl is-active docker
```

![Container after reboot](images/project7/09-after-reboot.png)

The container retained the same ID, `d96698531b2d`, and was running without having to start it manually. This confirms that the restart policy works correctly.


## Part 2 - Listen

### Installing Webhook

I installed webhook on my EC2 instance using:

```bash
sudo apt install -y webhook
```

I verified the installation using:

```bash
webhook -version
which webhook
```

The installed version was 2.8.0 and the executable was located at `/usr/bin/webhook`.

### Webhook Configuration

I created a JSON configuration file called `hooks.json` inside the deployment directory.

[Link to hooks.json](deployment/hooks.json)

The hook is called `redeploy` and executes the refresh script located at `/home/ubuntu/deployment/refresh.sh`.

The webhook listens on port 9000 and uses the following endpoint:

http://100.63.21.56:9000/hooks/redeploy

### Trigger Rules and Security

I configured several trigger rules to make sure that the refresh script is only executed when the correct request is received.

The following conditions must be satisfied:

- The request must have a valid HMAC-SHA256 signature.
- The GitHub event must be `workflow_run`.
- The action must be `completed`.
- The workflow conclusion must be `success`.
- The workflow name must be `Docker Image CI`.

I generated a random secret using OpenSSL:

```bash
openssl rand -hex 32 > ~/.project7-webhook-secret
chmod 600 ~/.project7-webhook-secret
```

The actual secret is stored on the EC2 instance and is not included in the GitHub repository. The repository version of hooks.json contains a placeholder instead.

### Configuring Webhook as a Service

I created a systemd service to keep webhook running in the background and start it automatically when the EC2 instance boots.

[Link to webhook.service](deployment/webhook.service)

The service runs as the ubuntu user and has access to the Docker group. It depends on Docker and is configured to restart if it fails.

I installed and enabled the service using:

```bash
sudo systemctl disable --now webhook
sudo install -m 644 ~/deployment/webhook.service /etc/systemd/system/webhook.service
sudo systemctl daemon-reload
sudo systemctl enable --now webhook
```

I checked the webhook logs using:

```bash
sudo journalctl -u webhook -b --no-pager -n 20
```

![Hook loaded](images/project7/10-hook-loaded.png)

The logs show that the redeploy hook was successfully loaded and was listening on port 9000.

I also checked the service status:

```bash
systemctl status webhook --no-pager
```

![Webhook service](images/project7/11-webhook-service.png)

The service was active and enabled.

### Webhook Reboot Test

After restarting the EC2 instance, I verified that webhook started automatically without any manual intervention.

```bash
uptime
systemctl status webhook --no-pager
```

![Webhook after reboot](images/project7/12-service-after-reboot.png)

The service was active and the redeploy hook was loaded successfully after the reboot.

### Testing an Unauthorized Request

I sent a POST request from my Mac without including an authentication signature.

```bash
curl -i -X POST http://100.63.21.56:9000/hooks/redeploy -H "Content-Type: application/json" -d '{}'
```

![Rejected request](images/project7/13-webhook-rejected.png)

The server returned HTTP 403 Forbidden because the trigger rules were not satisfied.

I checked the container and webhook logs to verify that the refresh script was not executed.

![Rejected request logs](images/project7/14-webhook-rejected-logs.png)

The container ID remained `d96698531b2d`, confirming that the unauthorized request did not replace the container.

### Testing an Authorized Request

I created a test JSON payload simulating a successful GitHub Actions workflow.

```bash
payload='{"action":"completed","workflow_run":{"conclusion":"success","name":"Docker Image CI"}}'
```

I generated an HMAC-SHA256 signature using Python and the secret stored on my EC2 instance.

I then sent the signed request to the local webhook endpoint:

```bash
curl -i -X POST http://127.0.0.1:9000/hooks/redeploy -H "Content-Type: application/json" -H "X-GitHub-Event: workflow_run" -H "X-Hub-Signature-256: sha256=$signature" -d "$payload"
```

![Accepted request](images/project7/15-webhook-accepted.png)

The webhook returned HTTP 200 OK with the message "Deployment triggered".

I checked the running container and webhook logs again.

![Successful webhook execution](images/project7/16-webhook-accepted-logs.png)

The logs confirmed that refresh.sh was executed successfully. The container ID changed from `d96698531b2d` to `8cb1ec60ecf1`.

This demonstrates that the webhook can reject unauthorized requests and automatically replace the container when a valid request is received.

This test was performed locally on the EC2 instance. The actual GitHub webhook integration will be configured and tested in Part 3.


## Part 3 - Send a Payload

### Configuring the GitHub Webhook

I configured a webhook in my GitHub repository by going to Settings > Webhooks > Add webhook.

I used the following configuration:

| Setting | Value |
| --- | --- |
| Payload URL | http://100.63.21.56:9000/hooks/redeploy |
| Content type | application/json |
| Secret | Secret generated on the EC2 instance |
| Event | Workflow runs |
| Active | Yes |

I used the same secret that was configured in the hooks.json file on the EC2 instance. The actual secret is not included in the repository for security reasons.

I selected the Workflow runs event because I wanted the deployment to happen only after the Docker Image CI workflow completed successfully.

The initial ping request returned HTTP 403 because it did not satisfy the trigger rules. This was expected.

### Updating the Website

To test continuous deployment, I modified the index.html file in the web-content directory.

[Link to index.html](web-content/index.html)

I changed the website title from Project 6 to Project 7, updated the project description, and added information about version 1.2.0 and continuous deployment.

I committed and pushed these changes to GitHub:

```bash
git add web-content/index.html
git commit -m "Update website for Project 7 continuous deployment"
git push origin main
```

### Creating a New Version

I created a new Git tag using semantic versioning.

```bash
git tag -a v1.2.0 -m "Version 1.2.0 - Continuous Deployment"
git push origin v1.2.0
```

Pushing the new tag triggered the GitHub Actions workflow that was originally configured in Project 6.

[Link to GitHub Actions workflow](.github/workflows/docker-publish.yml)

### GitHub Actions

The Docker Image CI workflow built the new Docker image and published it to Docker Hub.

The workflow completed successfully in 38 seconds.

![Successful GitHub Actions workflow](images/project7/17-github-actions-success.png)

### GitHub Webhook Deliveries

After the workflow was triggered, GitHub sent several webhook requests to my EC2 instance.

![GitHub webhook deliveries](images/project7/18-github-webhook-deliveries.png)

The results were:

| Event | HTTP Response |
| --- | --- |
| ping | 403 Forbidden |
| workflow_run.requested | 403 Forbidden |
| workflow_run.in_progress | 403 Forbidden |
| workflow_run.completed | 200 OK |

The requested and in_progress events were rejected because the workflow had not completed successfully yet.

The completed event satisfied all the trigger rules and returned HTTP 200 with the message "Deployment triggered".

![Successful webhook response](images/project7/19-webhook-success-response.png)

This confirms that GitHub was able to communicate with the webhook running on my EC2 instance.

### Docker Hub

I checked my Docker Hub repository to verify that the new image was published.

[Link to Docker Hub repository](https://hub.docker.com/r/ignaciooga/ceg3120-site/tags)

The following tags were updated:

- latest
- 1
- 1.2

![Updated Docker Hub tags](images/project7/20-dockerhub-v1-2-tags.png)

The latest tag is the one used by my refresh script to download the newest version of the website.

### Automatic Deployment on AWS

I checked the running container and the Docker image on my EC2 instance using:

```bash
docker ps
docker images
```

I also checked the webhook logs:

```bash
sudo journalctl -u webhook --since "2026-12-04 22:55:00 UTC" --until "2026-12-04 23:06:25 UTC" --no-pager
```

![Automatic deployment logs](images/project7/21-automatic-deployment-logs.png)

The logs show that the webhook received the successful workflow notification and automatically executed the refresh.sh script.

The script stopped and removed the previous container, downloaded the updated image from Docker Hub, and started a new container.

The container IDs before and after the automatic deployment were:

| Container | ID |
| --- | --- |
| Previous container | 8cb1ec60ecf1 |
| New container | 1e01326b50ee |

The change in container ID and the webhook logs confirm that the deployment was executed automatically.

My AWS Academy Learner Lab session expired after the deployment. When I restarted the lab and connected through SSH again, the new container was still available and had started automatically.

### Verifying the Updated Website

Finally, I opened the website in my browser using the Elastic IP address of my EC2 instance.

http://100.63.21.56/index.html

![Website after automatic deployment](images/project7/22-website-after-deployment.png)

The website displayed the new Project 7 title and version 1.2.0.

I did not manually execute the refresh script, pull the new Docker image, or replace the container after publishing the new Git tag.

This confirms that the continuous deployment process worked successfully, from pushing a new version to GitHub to displaying the updated website on AWS.

For this project, I used HTTP for the webhook connection. The HMAC-SHA256 signature provides authentication and integrity verification, but HTTPS would be preferable in a production environment.