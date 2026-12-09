# ==============================================================================
# AWS APP RUNNER & ECS TRAINING COMMANDS
# ==============================================================================

# Note: provision the initial App Runner service and IAM roles with Terraform
# (`make tf_apply`) first; production CD uses .github/workflows/deploy.yml.
apprunner_list: ## List AWS App Runner services in the active region
	$(call check_vars, AWS_REGION)
	@echo "📋 Listing App Runner services..."
	aws apprunner list-services --region $(AWS_REGION)

apprunner_deploy: ## Update the AWS App Runner service with the :prod ECR image
	$(call check_vars, APPRUNNER_SERVICE_NAME AWS_ACCOUNT_ID AWS_REGION ECR_REPO S3_BUCKET)
	$(call confirm_action, Deploy image to AWS App Runner, APPRUNNER_SERVICE_NAME AWS_REGION ECR_REPO)
	@SERVICE_ARN=$$(aws apprunner list-services --region $(AWS_REGION) \
		--query "ServiceSummaryList[?ServiceName=='$(APPRUNNER_SERVICE_NAME)'].ServiceArn | [0]" \
		--output text); \
	if [ -z "$$SERVICE_ARN" ] || [ "$$SERVICE_ARN" = "None" ]; then \
		echo "❌ App Runner service '$(APPRUNNER_SERVICE_NAME)' not found. Run 'make tf_apply' first to create it." >&2; \
		exit 1; \
	fi; \
	IMAGE_URI="$(AWS_ACCOUNT_ID).dkr.ecr.$(AWS_REGION).amazonaws.com/$(ECR_REPO):prod"; \
	echo "🚀 Updating App Runner service $(APPRUNNER_SERVICE_NAME) with $$IMAGE_URI..."; \
	aws apprunner update-service \
		--service-arn "$$SERVICE_ARN" \
		--region $(AWS_REGION) \
		--source-configuration "{\"ImageRepository\":{\"ImageIdentifier\":\"$$IMAGE_URI\",\"ImageRepositoryType\":\"ECR\",\"ImageConfiguration\":{\"Port\":\"8000\",\"RuntimeEnvironmentVariables\":{\"LOG_FORMAT\":\"json\",\"MODEL_TARGET\":\"$(or $(MODEL_TARGET),s3)\",\"S3_BUCKET\":\"$(S3_BUCKET)\",\"AWS_REGION\":\"$(AWS_REGION)\"}}}}"

apprunner_url: ## Retrieve the HTTPS URL of the deployed App Runner API
	$(call check_vars, APPRUNNER_SERVICE_NAME AWS_REGION)
	@echo "🌍 Your API is live at:"
	@URL=$$(aws apprunner list-services --region $(AWS_REGION) \
		--query "ServiceSummaryList[?ServiceName=='$(APPRUNNER_SERVICE_NAME)'].ServiceUrl | [0]" \
		--output text); \
	echo "https://$$URL"

apprunner_logs: ## Tail application logs of the AWS App Runner service
	$(call check_vars, APPRUNNER_SERVICE_NAME AWS_REGION)
	@SERVICE_ID=$$(aws apprunner list-services --region $(AWS_REGION) \
		--query "ServiceSummaryList[?ServiceName=='$(APPRUNNER_SERVICE_NAME)'].ServiceId | [0]" \
		--output text); \
	if [ -z "$$SERVICE_ID" ] || [ "$$SERVICE_ID" = "None" ]; then \
		echo "❌ App Runner service '$(APPRUNNER_SERVICE_NAME)' not found." >&2; \
		exit 1; \
	fi; \
	echo "📜 Fetching App Runner logs for $(APPRUNNER_SERVICE_NAME)..."; \
	aws logs tail "/aws/apprunner/$(APPRUNNER_SERVICE_NAME)/$$SERVICE_ID/application" \
		--since 1h \
		--region $(AWS_REGION)

apprunner_delete: ## Delete the AWS App Runner service and take the API offline
	$(call check_vars, APPRUNNER_SERVICE_NAME AWS_REGION)
	$(call confirm_action, Delete the AWS App Runner service, APPRUNNER_SERVICE_NAME AWS_REGION)
	@SERVICE_ARN=$$(aws apprunner list-services --region $(AWS_REGION) \
		--query "ServiceSummaryList[?ServiceName=='$(APPRUNNER_SERVICE_NAME)'].ServiceArn | [0]" \
		--output text); \
	if [ -z "$$SERVICE_ARN" ] || [ "$$SERVICE_ARN" = "None" ]; then \
		echo "❌ App Runner service '$(APPRUNNER_SERVICE_NAME)' not found." >&2; \
		exit 1; \
	fi; \
	echo "🗑️ Deleting App Runner service $(APPRUNNER_SERVICE_NAME)..."; \
	aws apprunner delete-service \
		--service-arn "$$SERVICE_ARN" \
		--region $(AWS_REGION)

ECS_CLUSTER ?= $(APPRUNNER_SERVICE_NAME)-cluster
ECS_TASK_DEFINITION ?= $(APPRUNNER_SERVICE_NAME)-train

ecs_train_run: ## Run the containerized training task on ECS Fargate (requires ECS_SUBNETS)
	$(call check_vars, APPRUNNER_SERVICE_NAME AWS_REGION ECS_SUBNETS)
	$(call confirm_action, Run ECS Fargate training task, ECS_CLUSTER ECS_TASK_DEFINITION AWS_REGION ECS_SUBNETS)
	@echo "🏋️ Running ECS training task $(ECS_TASK_DEFINITION)..."
	aws ecs run-task \
		--cluster $(ECS_CLUSTER) \
		--task-definition $(ECS_TASK_DEFINITION) \
		--launch-type FARGATE \
		--network-configuration "awsvpcConfiguration={subnets=[$(ECS_SUBNETS)],assignPublicIp=ENABLED}" \
		--region $(AWS_REGION)
