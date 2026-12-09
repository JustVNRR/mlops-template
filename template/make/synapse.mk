# ==============================================================================
# AZURE SYNAPSE SERVERLESS SQL COMMANDS
# ==============================================================================

synapse_create_workspace: ## Create ADLS Gen2 storage and Azure Synapse Serverless workspace
	$(call check_vars, AZURE_RESOURCE_GROUP SYNAPSE_WORKSPACE SYNAPSE_STORAGE_ACCOUNT AZURE_LOCATION)
	$(call confirm_action, Create Synapse workspace and ADLS Gen2 storage, AZURE_RESOURCE_GROUP SYNAPSE_WORKSPACE SYNAPSE_STORAGE_ACCOUNT AZURE_LOCATION)
	@echo "🗄️ Creating ADLS Gen2 storage account $(SYNAPSE_STORAGE_ACCOUNT)..."
	az storage account create \
		--name $(SYNAPSE_STORAGE_ACCOUNT) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--location $(AZURE_LOCATION) \
		--sku Standard_LRS \
		--kind StorageV2 \
		--enable-hierarchical-namespace true \
		--allow-blob-public-access false
	az storage fs create \
		--name synapse \
		--account-name $(SYNAPSE_STORAGE_ACCOUNT) \
		--auth-mode login
	@echo "🏛️ Creating Azure Synapse workspace $(SYNAPSE_WORKSPACE)..."
	az synapse workspace create \
		--name $(SYNAPSE_WORKSPACE) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--storage-account $(SYNAPSE_STORAGE_ACCOUNT) \
		--file-system synapse \
		--sql-admin-login-user sqladminuser \
		--location $(AZURE_LOCATION)

synapse_show: ## Show details of the Azure Synapse workspace
	$(call check_vars, AZURE_RESOURCE_GROUP SYNAPSE_WORKSPACE)
	@echo "📋 Inspecting Synapse workspace $(SYNAPSE_WORKSPACE)..."
	az synapse workspace show \
		--name $(SYNAPSE_WORKSPACE) \
		--resource-group $(AZURE_RESOURCE_GROUP)

synapse_sql_endpoint: ## Print the serverless SQL on-demand endpoint
	$(call check_vars, AZURE_RESOURCE_GROUP SYNAPSE_WORKSPACE)
	@echo "🌍 Synapse Serverless SQL endpoint:"
	@az synapse workspace show \
		--name $(SYNAPSE_WORKSPACE) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--query "connectivityEndpoints.sqlOnDemand" \
		--output tsv

synapse_delete_workspace: ## Delete the Azure Synapse workspace
	$(call check_vars, AZURE_RESOURCE_GROUP SYNAPSE_WORKSPACE)
	$(call confirm_action, Delete Azure Synapse workspace, AZURE_RESOURCE_GROUP SYNAPSE_WORKSPACE)
	@echo "💣 Deleting Synapse workspace $(SYNAPSE_WORKSPACE)..."
	az synapse workspace delete \
		--name $(SYNAPSE_WORKSPACE) \
		--resource-group $(AZURE_RESOURCE_GROUP) \
		--yes
