#!/bin/bash

set -e

# Stop and remove the old container
if docker container inspect project7-site > /dev/null 2>&1; then
    docker stop project7-site
    docker rm project7-site
fi

# Pull the latest image from DockerHub
docker pull ignaciooga/ceg3120-site:latest

# Run the new container
docker run -d --restart unless-stopped \
    --name project7-site \
    -p 80:80 \
    ignaciooga/ceg3120-site:latest
