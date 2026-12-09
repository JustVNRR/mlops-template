# ==============================================================================
# AWS INFRASTRUCTURE & S3 COMMANDS
# ==============================================================================

aws_whoami: ## Verify active AWS caller identity and region
	@echo "🪪 Checking active AWS identity..."
	aws sts get-caller-identity --region $(AWS_REGION)

s3_list_buckets: ## List all S3 buckets in the AWS account
	@echo "🪣 Listing S3 buckets..."
	aws s3 ls --region $(AWS_REGION)

s3_create_bucket: ## Create the S3 bucket for data and models with versioning enabled
	$(call check_vars, S3_BUCKET AWS_REGION)
	$(call confirm_action, Create S3 bucket, S3_BUCKET AWS_REGION)
	@echo "🪣 Creating bucket s3://$(S3_BUCKET)..."
	@if [ "$(AWS_REGION)" = "us-east-1" ]; then \
		aws s3api create-bucket --bucket $(S3_BUCKET) --region $(AWS_REGION); \
	else \
		aws s3api create-bucket --bucket $(S3_BUCKET) --region $(AWS_REGION) \
			--create-bucket-configuration LocationConstraint=$(AWS_REGION); \
	fi
	aws s3api put-bucket-versioning \
		--bucket $(S3_BUCKET) \
		--versioning-configuration Status=Enabled \
		--region $(AWS_REGION)

s3_delete_bucket: ## Delete the S3 bucket and all its contents
	$(call check_vars, S3_BUCKET AWS_REGION)
	$(call confirm_action, Delete the S3 bucket and all objects inside it, S3_BUCKET AWS_REGION)
	@echo "💣 Deleting bucket s3://$(S3_BUCKET)..."
	aws s3 rb s3://$(S3_BUCKET) --force --region $(AWS_REGION)
