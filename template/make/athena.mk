# ==============================================================================
# AMAZON ATHENA (SERVERLESS SQL) COMMANDS
# ==============================================================================

athena_create_db: ## Create the Athena/Glue database
	$(call check_vars, ATHENA_DATABASE S3_BUCKET AWS_REGION)
	$(call confirm_action, Create Athena database, ATHENA_DATABASE S3_BUCKET AWS_REGION)
	@echo "🗄️ Creating Athena database $(ATHENA_DATABASE)..."
	aws athena start-query-execution \
		--query-string "CREATE DATABASE IF NOT EXISTS $(ATHENA_DATABASE)" \
		--result-configuration "OutputLocation=s3://$(S3_BUCKET)/athena-results/" \
		--region $(AWS_REGION)

athena_show: ## List Glue Data Catalog tables in the Athena database
	$(call check_vars, ATHENA_DATABASE AWS_REGION)
	@echo "📋 Listing tables in database $(ATHENA_DATABASE)..."
	aws glue get-tables \
		--database-name $(ATHENA_DATABASE) \
		--region $(AWS_REGION) \
		--query "TableList[].Name"

athena_query: ## Run an ad-hoc Athena SQL query (req: QUERY)
	$(call check_vars, QUERY ATHENA_DATABASE S3_BUCKET AWS_REGION)
	@echo "🔍 Running Athena query on $(ATHENA_DATABASE)..."
	aws athena start-query-execution \
		--query-string "$(QUERY)" \
		--query-execution-context "Database=$(ATHENA_DATABASE)" \
		--result-configuration "OutputLocation=s3://$(S3_BUCKET)/athena-results/" \
		--region $(AWS_REGION)

athena_delete_db: ## Drop the Athena database and its catalog tables
	$(call check_vars, ATHENA_DATABASE S3_BUCKET AWS_REGION)
	$(call confirm_action, Drop Athena database and tables, ATHENA_DATABASE AWS_REGION)
	@echo "💣 Dropping Athena database $(ATHENA_DATABASE)..."
	aws athena start-query-execution \
		--query-string "DROP DATABASE IF EXISTS $(ATHENA_DATABASE) CASCADE" \
		--result-configuration "OutputLocation=s3://$(S3_BUCKET)/athena-results/" \
		--region $(AWS_REGION)
