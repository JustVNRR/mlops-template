# ==============================================================================
# AZURE CONTAINER REGISTRY (ACR) COMMANDS
# ==============================================================================
# Everything here needs an Azure subscription, so this file is only shipped to
# a project built with `azure`. Local Docker commands live in `docker.mk`.

acr_create: ## Create the Azure Container Registry (Basic SKU)
	$(call check_vars, AZURE_RESOURCE_GROUP ACR_NAME AZURE_LOCATION)
	$(call confirm_action, Create Azure Container Registry, AZURE_RESOURCE_GROUP ACR_NAME AZURE_LOCATION)
	@if az acr show --name $(ACR_NAME) --resource-group $(AZURE_RESOURCE_GROUP) >/dev/null 2>&1; then \
		echo "ℹ️  Registry $(ACR_NAME) already exists."; \
	else \
		echo "📦 Creating ACR $(ACR_NAME)..."; \
		az acr create \
			--name $(ACR_NAME) \
			--resource-group $(AZURE_RESOURCE_GROUP) \
			--location $(AZURE_LOCATION) \
			--sku Basic \
			--admin-enabled false; \
	fi

acr_auth: ## Authenticate local Docker against Azure Container Registry
	$(call check_vars, ACR_NAME)
	@echo "🔑 Logging Docker into $(ACR_NAME).azurecr.io..."
	az acr login --name $(ACR_NAME)

acr_build: ## Build the production image (linux/amd64) for ACR
	$(call check_vars, DOCKER_BASE_IMAGE DOCKER_LOCAL_IMAGE ACR_NAME)
	@echo "🏗️ Building production image for ACR..."
	docker build \
		--platform linux/amd64 \
		--build-arg DOCKER_BASE_IMAGE=$(DOCKER_BASE_IMAGE) \
		-t $(ACR_NAME).azurecr.io/$(DOCKER_LOCAL_IMAGE):prod \
		.

acr_push: ## Push the production image to Azure Container Registry
	$(call check_vars, DOCKER_LOCAL_IMAGE ACR_NAME)
	$(call confirm_action, Push production image to ACR, ACR_NAME DOCKER_LOCAL_IMAGE)
	@echo "🚀 Pushing image to ACR..."
	docker push $(ACR_NAME).azurecr.io/$(DOCKER_LOCAL_IMAGE):prod
