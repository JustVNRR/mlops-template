# ==============================================================================
# AZURE CONTAINER APPS (SERVING & TRAINING JOB) COMMANDS
# ==============================================================================

# Note: provision the initial Container App, Environment and Managed Identity
# with Terraform (`make tf_apply`) first; CD uses .github/workflows/deploy.yml.
aca_list: ## List Container Apps in the resource group
	$(call check_vars, AZURE_RESOURCE_GROUP)
	@echo "📋 Listing Azure Container Apps..."
	az containerapp list --resource-group $(AZURE_RESOURCE_GROUP) --output table

aca_deploy: ## Update Azure Container App with the :prod ACR image
	$(call check_vars, AZURE_RESOURCE_GROUP ACA_APP_NAME ACR_NAME DOCKER_LOCAL_IMAGE AZURE_STORAGE_ACCOUNT AZURE_STORAGE_CONTAINER)
	$(call confirm_action, Deploy image to Azure Container Apps, AZURE_RESOURCE_GROUP ACA_APP_NAME ACR_NAME DOCKER_LOCAL_IMAGE)
	@echo "🚀 Updating Container App $(ACA_APP_NAME)..."
	az containerapp update \
		--name $(ACA_APP_NAME) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--image $(ACR_NAME).azurecr.io/$(DOCKER_LOCAL_IMAGE):prod \
		--set-env-vars \
			LOG_FORMAT=json \
			MODEL_TARGET=$(or $(MODEL_TARGET),azure_blob) \
			AZURE_STORAGE_ACCOUNT=$(AZURE_STORAGE_ACCOUNT) \
			AZURE_STORAGE_CONTAINER=$(AZURE_STORAGE_CONTAINER)

aca_url: ## Retrieve the HTTPS URL of the deployed Container App
	$(call check_vars, AZURE_RESOURCE_GROUP ACA_APP_NAME)
	@echo "🌍 Your API is live at:"
	@FQDN=$$(az containerapp show \
		--name $(ACA_APP_NAME) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--query "properties.configuration.ingress.fqdn" \
		--output tsv); \
	echo "https://$$FQDN"

aca_logs: ## Stream recent logs from the Container App
	$(call check_vars, AZURE_RESOURCE_GROUP ACA_APP_NAME)
	@echo "📜 Fetching Container App logs for $(ACA_APP_NAME)..."
	az containerapp logs show \
		--name $(ACA_APP_NAME) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--tail 50

aca_delete: ## Delete the Azure Container App and take the API offline
	$(call check_vars, AZURE_RESOURCE_GROUP ACA_APP_NAME)
	$(call confirm_action, Delete the Azure Container App, AZURE_RESOURCE_GROUP ACA_APP_NAME)
	@echo "🗑️ Deleting Container App $(ACA_APP_NAME)..."
	az containerapp delete \
		--name $(ACA_APP_NAME) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--yes

aca_job_run: ## Start the containerized training job on Azure Container Apps
	$(call check_vars, AZURE_RESOURCE_GROUP ACA_APP_NAME)
	$(call confirm_action, Start Azure Container Apps training job, AZURE_RESOURCE_GROUP ACA_APP_NAME)
	@echo "🏋️ Starting Container App Job $(ACA_APP_NAME)-train..."
	az containerapp job start \
		--name $(ACA_APP_NAME)-train \
		--resource-group $(AZURE_RESOURCE_GROUP)
