.PHONY: help init check plan up status down verify-up verify-down
help:
	@echo "AWS playground only (us-east-1)"
	@echo "  make init    Initialize and verify the playground backend"
	@echo "  make check   Check formatting and validate"
	@echo "  make plan    Preview changes"
	@echo "  make up      Apply interactively"
	@echo "  make status  List tracked addresses without provisioning"
	@echo "  make down    Destroy playground resources interactively"
	@echo "  make verify-up    Check live VPC, remote state and Terraform drift"
	@echo "  make verify-down  Check teardown and persistent state"

init check plan up status down verify-up verify-down:
	@bash scripts/playground.sh "$@"
