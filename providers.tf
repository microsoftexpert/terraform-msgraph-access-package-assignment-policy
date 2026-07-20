##############################################################################
# terraform-msgraph-access-package-assignment-policy — providers.tf
#
# No provider {} block — auth, tenant, and API version selection are caller concerns configured
# once in the root module (per this module suite's authentication-model convention).
##############################################################################

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 msgraph = {
 source = "microsoft/msgraph"
 version = "0.3.0"
 }
 }
}
