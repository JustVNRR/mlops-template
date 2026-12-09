# ==============================================================================
# 🏗️ TERRAFORM / OPENTOFU INFRASTRUCTURE COMMANDS
# ==============================================================================
TF_DIR ?= infra/terraform

tf_init: ## Initialize Terraform providers and backend
	@echo "🔧 Initializing Terraform in $(TF_DIR)..."
	terraform -chdir=$(TF_DIR) init

tf_plan: ## Preview infrastructure changes
	@echo "📋 Planning Terraform changes..."
	terraform -chdir=$(TF_DIR) plan

tf_apply: ## Apply infrastructure changes (creates/updates cloud resources)
	$(call confirm_action, Apply Terraform infrastructure changes, TF_DIR)
	@echo "🚀 Applying Terraform changes..."
	terraform -chdir=$(TF_DIR) apply

tf_destroy: ## Destroy Terraform-managed cloud resources
	$(call confirm_action, Destroy all Terraform-managed infrastructure, TF_DIR)
	@echo "💣 Destroying Terraform infrastructure..."
	terraform -chdir=$(TF_DIR) destroy
