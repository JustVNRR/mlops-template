# ==============================================================================
# AZURE INFRASTRUCTURE & BLOB STORAGE COMMANDS
# ==============================================================================

azure_whoami: ## Verify active Azure CLI subscription and tenant
	@echo "🪪 Checking active Azure account..."
	az account show --output table

azure_create_rg: ## Create the Azure Resource Group
	$(call check_vars, AZURE_RESOURCE_GROUP AZURE_LOCATION)
	$(call confirm_action, Create Azure Resource Group, AZURE_RESOURCE_GROUP AZURE_LOCATION)
	@echo "📦 Creating Resource Group $(AZURE_RESOURCE_GROUP)..."
	az group create \
		--name $(AZURE_RESOURCE_GROUP) \
		--location $(AZURE_LOCATION)

azure_create_storage: ## Create Azure Storage Account and private models container
	$(call check_vars, AZURE_RESOURCE_GROUP AZURE_STORAGE_ACCOUNT AZURE_STORAGE_CONTAINER AZURE_LOCATION)
	$(call confirm_action, Create Azure Storage Account & container, AZURE_RESOURCE_GROUP AZURE_STORAGE_ACCOUNT AZURE_STORAGE_CONTAINER AZURE_LOCATION)
	@echo "🗄️ Creating Storage Account $(AZURE_STORAGE_ACCOUNT)..."
	az storage account create \
		--name $(AZURE_STORAGE_ACCOUNT) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--location $(AZURE_LOCATION) \
		--sku Standard_LRS \
		--allow-blob-public-access false
	az storage container create \
		--name $(AZURE_STORAGE_CONTAINER) \
		--account-name $(AZURE_STORAGE_ACCOUNT) \
		--auth-mode login

azure_delete_rg: ## Delete the Azure Resource Group and all resources inside it
	$(call check_vars, AZURE_RESOURCE_GROUP)
	$(call confirm_action, Delete Azure Resource Group and all its resources, AZURE_RESOURCE_GROUP)
	@echo "💣 Deleting Resource Group $(AZURE_RESOURCE_GROUP)..."
	az group delete --name $(AZURE_RESOURCE_GROUP) --yes --no-wait
