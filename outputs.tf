##############################################################################
# terraform-msgraph-access-package-assignment-policy — outputs.tf
#
# id first (primary output — Graph's universal cross-resource reference type), then display_name.
# Never a secret output — this entity has no credential-bearing properties.
##############################################################################

output "id" {
 description = "Graph object id (GUID) of the accessPackageAssignmentPolicy. Primary output — the cross-module reference an accessPackageAssignmentRequest or a reporting/audit consumer would reference by id."
 value = msgraph_resource.this.id
}

output "display_name" {
 description = "The policy's displayName, as provided to this module."
 value = var.display_name
}
