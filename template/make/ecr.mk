# ==============================================================================
# ECR — THE PRODUCTION IMAGE ON AWS
# ==============================================================================
# Everything here needs an AWS account, so this file is only shipped to a
# project built with `aws`. Local Docker build/run commands live in `docker.mk`.

ecr_create: ## Create the Amazon ECR repository for serving images
	$(call check_vars, ECR_REPO AWS_REGION)
	$(call confirm_action, Create Amazon ECR repository, ECR_REPO AWS_REGION)
	@if aws ecr describe-repositories --repository-names $(ECR_REPO) --region $(AWS_REGION) >/dev/null 2>&1; then \
		echo "ℹ️  Repository $(ECR_REPO) already exists."; \
	else \
		echo "📦 Creating ECR repository $(ECR_REPO)..."; \
		aws ecr create-repository \
			--repository-name $(ECR_REPO) \
			--image-scanning-configuration scanOnPush=true \
			--region $(AWS_REGION); \
	fi

ecr_auth: ## Authenticate local Docker against Amazon ECR
	$(call check_vars, AWS_ACCOUNT_ID AWS_REGION)
	@echo "🔑 Configuring Docker authentication for ECR..."
	aws ecr get-login-password --region $(AWS_REGION) | \
		docker login --username AWS --password-stdin $(AWS_ACCOUNT_ID).dkr.ecr.$(AWS_REGION).amazonaws.com

ecr_build: ## Build the production image (linux/amd64) for ECR
	$(call check_vars, DOCKER_BASE_IMAGE AWS_ACCOUNT_ID AWS_REGION ECR_REPO)
	@echo "🏗️ Building production image for ECR..."
	docker build \
		--platform linux/amd64 \
		--build-arg DOCKER_BASE_IMAGE=$(DOCKER_BASE_IMAGE) \
		-t $(AWS_ACCOUNT_ID).dkr.ecr.$(AWS_REGION).amazonaws.com/$(ECR_REPO):prod \
		.

ecr_push: ## Push the production image to Amazon ECR
	$(call check_vars, AWS_ACCOUNT_ID AWS_REGION ECR_REPO)
	$(call confirm_action, Push production image to ECR, AWS_ACCOUNT_ID AWS_REGION ECR_REPO)
	@echo "🚀 Pushing image to ECR..."
	docker push $(AWS_ACCOUNT_ID).dkr.ecr.$(AWS_REGION).amazonaws.com/$(ECR_REPO):prod
