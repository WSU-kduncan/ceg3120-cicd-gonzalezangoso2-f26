# CEG3120 - Course Work

Course work for CEG 3120 at Wright State University, Department of Computer Science and Engineering.

This repository contains Projects 6 and 7, which together implement a continuous integration and continuous deployment (CI/CD) pipeline using Docker, GitHub Actions, Docker Hub, and AWS EC2.

## Project 6 - Continuous Integration

This project focuses on containerizing a website with Docker, automating image builds and publication using GitHub Actions, and implementing semantic versioning with Git tags.

[View Project 6 Documentation](README-CI.md)

## Project 7 - Continuous Deployment

This project extends Project 6 by implementing automatic deployment on an AWS EC2 instance using GitHub webhooks, a Bash refresh script, and a systemd service.

[View Project 7 Documentation](README-CD.md)

## Repository Contents

- `web-content/` - Website HTML and CSS files.
- `Dockerfile` - Instructions for building the Docker image.
- `.github/workflows/` - GitHub Actions workflow configuration.
- `deployment/` - Container refresh script, webhook configuration, and systemd service.
- `images/` - Screenshots and testing evidence for both projects.