# 🔷 Microsoft Graph **Access Package Assignment Policy** Terraform Module

> Manages the full create/read/update/delete lifecycle of an Entra ID Entitlement Management
> `accessPackageAssignmentPolicy` object (Microsoft Graph v1.0
> `identityGovernance/entitlementManagement/assignmentPolicies` endpoint) via a single
> `msgraph_resource.this`, targeting `microsoft/msgraph` `0.3.0`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?style=flat-square&logo=terraform&logoColor=white)
![msgraph](https://img.shields.io/badge/microsoft%2Fmsgraph-0.3.0-0078D4?style=flat-square)
![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB?style=flat-square)
![Type](https://img.shields.io/badge/type-standalone-8957E5?style=flat-square)
![Resources](https://img.shields.io/badge/resources-1-2E7D32?style=flat-square)

---

## 🧩 Overview

- 📋 Provisions an access package assignment policy via `POST.../assignmentPolicies` — defining who can
 request or be assigned an access package, whether requests need approval, when assignments expire, and
 whether assignments require periodic access reviews.
- 🧱 Mirrors the Graph `accessPackageAssignmentPolicy` resource type's documented writable surface as
 deeply-typed nested `object` schemas for `requestorSettings`, `requestApprovalSettings` (including
 ordered `stages` and their six polymorphic approver subtypes), `reviewSettings`, `specificAllowedTargets`,
 and `automaticRequestSettings` — every polymorphic subject entry (`singleUser` / `groupMembers` /
 `requestorManager` / `internalSponsors` / `externalSponsors` / `targetUserSponsors`) is validated by
 `type` before it can reach a `plan`.
- 🔗 Consumes an `access-package` module's `id` by reference (`accessPackage.id`, documented-immutable) and
 `user` / `group` module ids throughout its polymorphic subject collections — never reaches into those
 modules directly.
- 🔒 Defaults to the most restrictive documented posture on every axis this module controls:
 `allowed_target_scope = "notSpecified"` (no one is in scope until widened), every self-service /
 on-behalf-of boolean in `requestor_settings` defaults `false`, and `request_approval_settings` defaults
 to requiring approval — see 🧱 Design Principles.
- ⚠️ **This entity's Update operation is a Graph `PUT` (full-object replace), not a `PATCH` — the one
 material way this module differs from every other governance-domain module in this authoring batch
 (`administrative-unit`, `access-package`, `access-package-catalog` all use `PATCH`).** `main.tf` sets
 `update_method = "PUT"` explicitly and renders the **complete** policy object on every single `apply` —
 omitting a field a caller previously set (`stages`, `onBehalfRequestors`, `reviewSettings`,
 `automaticRequestSettings`, and similar) would otherwise silently clear it back to empty/default on the
 next `apply`. This is the single most important operational fact about this module — see ✅ Provider /
 Versions, 🧠 Architecture Notes, and 🔍 Troubleshooting, all of which restate it.

> 💡 **Why it matters:** an assignment policy is the actual governance surface of Entitlement Management —
> the access package itself is just a container. Getting the PUT-full-replace behavior wrong here is not a
> cosmetic bug: a well-meaning caller who adds one new field to a policy and assumes the rest is untouched
> (the normal, safe assumption with every other `PATCH`-based module in this catalog) can silently strip an
> existing approval workflow, review schedule, or requestor configuration back to Graph's bare defaults on
> the very next `apply`. This module's total-renderer design in `main.tf` exists specifically to make that
> failure mode structurally impossible from within the module — every field is always rendered, every time.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

This module has one real upstream `Consumes` dependency — the sibling `access-package` module's `id`,
confirmed by directory listing to exist only as `SCOPE.md` + prompt-file scaffold in this repository as of
this module's authoring (no `.tf` files yet) — plus `user` and `group` module ids consumed throughout its
polymorphic subject collections (`specific_allowed_targets`, `requestor_settings.on_behalf_requestors`,
`request_approval_settings.stages[*]`'s approver maps, `review_settings.{primary,fallback}_reviewers`).
`terraform-msgraph-user` and `terraform-msgraph-group` are, as of this module's authoring, the only two other
module directories in this repository confirmed by directory listing to contain real, authored `.tf` files
(both have `providers.tf`/`variables.tf`/`main.tf`/`outputs.tf`/`README.md`) — every other sibling
referenced anywhere in this README exists only as a design-record scaffold (and, for composite modules,
a separate `SCOPE.md`), not a consumable module yet.

```mermaid
flowchart LR
 Graph["Microsoft Graph<br/>Entra ID tenant<br/>(POST/GET/PUT/DELETE.../assignmentPolicies)"]:::external
 Policy["terraform-msgraph-access-package-assignment-policy<br/>(this module)"]:::thisModule
 AP["terraform-msgraph-access-package<br/>(planned catalog entry — not yet authored)"]:::sibling
 User["terraform-msgraph-user<br/>(authored — real.tf files exist)"]:::sibling
 Group["terraform-msgraph-group<br/>(authored — real.tf files exist)"]:::sibling

 AP -->|"accessPackage.id reference"| Policy
 User -->|"id consumed as singleUser target / approver / reviewer / on-behalf requestor"| Policy
 Group -->|"id consumed as groupMembers target / approver / reviewer / on-behalf requestor"| Policy
 Policy -->|"manages lifecycle of"| Graph

 classDef thisModule fill:#0078D4,color:#ffffff,stroke:#005A9E,stroke-width:2px
 classDef sibling fill:#005A9E,color:#ffffff,stroke:#003D66,stroke-width:1px
 classDef external fill:#EDEDED,color:#333333,stroke:#B0B0B0,stroke-width:1px
```

*Validated via the Mermaid Chart MCP before embedding (`valid: true`).*

---

## 🧬 What this builds

A single keystone resource — **no `for_each` children**, per this module's authoring instructions
("Author a standalone module: one keystone resource named `this`. No for_each children."). Every nested
collection (`specific_allowed_targets`, approvers, reviewers, `stages`) is rendered inline into the one
`body` argument via `for` expressions in `main.tf`'s `locals` block, not through separate Terraform
resources.

```mermaid
flowchart TD
 subgraph Inputs["Caller inputs"]
 I1["access_package_id, display_name<br/>(required)"]:::neutral
 I2["allowed_target_scope, description<br/>(optional, secure defaults)"]:::neutral
 I3["expiration<br/>(required — no Terraform-level default)"]:::neutral
 I4["specific_allowed_targets,<br/>automatic_request_settings<br/>(optional)"]:::neutral
 I5["requestor_settings, request_approval_settings<br/>(stages + approvers), review_settings<br/>(optional, secure defaults)"]:::neutral
 end

 This["msgraph_resource.this<br/>url = identityGovernance/entitlementManagement/assignmentPolicies<br/>update_method = PUT (full-object replace)"]:::thisModule

 subgraph Outputs["Outputs"]
 O1["id (primary)"]:::neutral
 O2["display_name"]:::neutral
 end

 I1 -->|"rendered into body"| This
 I2 -->|"rendered into body"| This
 I3 -->|"rendered into body.expiration"| This
 I4 -->|"rendered via for expressions into body"| This
 I5 -->|"rendered via for expressions into body, stages as an ordered list"| This
 This -->|"msgraph_resource.this.id"| O1
 This -.->|"echoed from var.display_name"| O2

 classDef thisModule fill:#0078D4,color:#ffffff,stroke:#005A9E,stroke-width:2px
 classDef neutral fill:#EDEDED,color:#333333,stroke:#B0B0B0,stroke-width:1px
```

*Validated via the Mermaid Chart MCP before embedding (`valid: true`).*

**Resource inventory**

| Resource | Type | Role |
|---|---|---|
| `msgraph_resource.this` | `msgraph_resource` | Keystone — full create/read/update/delete lifecycle of the Graph `accessPackageAssignmentPolicy` at `url = "identityGovernance/entitlementManagement/assignmentPolicies"`, `update_method = "PUT"` |

---

## ✅ Provider / Versions

| Item | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `microsoft/msgraph` | `0.3.0`, pinned exactly (pre-1.0 provider — no `~>` constraint) |
| Graph API version | `v1.0` (`identityGovernance/entitlementManagement/assignmentPolicies` endpoint) |
| Provider block | None in this module — the caller configures `provider "msgraph" {}` (auth, tenant, API version) in the root module |

**Schema notes that bite**

- **⚠️ CRITICAL — Update is a Graph `PUT` (full-object replace), not a `PATCH`.** Confirmed directly against
 the Update operation page's documented HTTP request: `PUT /identityGovernance/entitlementManagement/
 assignmentPolicies/{id}`. `main.tf` sets `update_method = "PUT"` explicitly on `msgraph_resource.this` —
 the provider's own default for this argument is `"PATCH"`, and leaving it at that default here would
 silently send partial-update semantics against an endpoint that actually requires every field on every
 call. Because of this, `main.tf` renders every variable — including every optional nested object, as an
 explicit `null`/empty default, never a conditionally-omitted map key — on every apply. A field left out
 of the payload is not "left alone" the way an omitted `PATCH` field would be; it is reset to empty/default.
 This is the one material way this module differs from every other governance-domain module in this
 authoring batch (`administrative-unit`, `access-package`, `access-package-catalog` all use `PATCH`).
- **`accessPackage.id` is documented-immutable, not force-new-enforced.** The Create operation requires the
 referenced access package to already exist; Graph's Update documentation shows no supported path for
 reassigning an existing policy to a different package. The `msgraph` provider's generic `msgraph_resource`
 has no per-body-key ForceNew concept of its own — consistent with how this catalog's other
 confirmed-immutable properties are handled (`terraform-msgraph-group`'s `mailNickname`,
 `terraform-msgraph-service-principal`'s `appId`), this module does not add a `lifecycle{}` /
 `replace_triggered_by` workaround. A changed `access_package_id` on an existing policy is attempted as an
 in-place PUT and is expected to fail at `apply`, not at `plan`.
- **`allowedTargetScope`'s Create-page/Update-page requiredness "disagreement" is resolved, not a real
 contradiction.** The Create page marks it "Optional."; the Update page marks it (and nearly everything
 else) "Required." — because Update is a full PUT, "Required in the complete replacement object" is not the
 same claim as "required at the object-model level." This module treats it as genuinely optional
 (`allowed_target_scope`, `optional`), defaulting to `"notSpecified"`, and renders it on every PUT
 regardless.
- **`allowedTargetScope` has ten legal values in this module, not eleven.** `allDirectoryAgentIdentities` is
 confirmed present on the resource-type and Update pages but **absent from the Create page's documented
 enum list** — excluded here per this library's "never invent/include an unconfirmed enum value" rule.
 Revisit if a future Graph update adds it to the Create page.
- **`expiration.type` is a confirmed four-value closed enum** (`notSpecified`, `noExpiration`,
 `afterDateTime`, `afterDuration`) — the same shared `expirationPattern` type used by
 `terraform-msgraph-pim-eligible-role-assignment`. `duration` and `end_date_time` are mutually exclusive,
 enforced by `validation {}`.
- **`automaticRequestSettings`'s mere presence, not a boolean flag, signals an auto-assignment policy.**
 Leave `automatic_request_settings` at its default `null` for a request-based policy; set it to a real
 object (even `{}`) to make this an automatic-assignment policy instead.
- **AUTOMATIC assignment policies require a stricter directory role** (Identity Governance Administrator)
 than request-based policies (Access package manager / Catalog owner) — a permission-tier fork not
 structurally enforced anywhere in Graph's API schema or this module's type system. Nothing in
 `automatic_request_settings`'s type prevents a caller lacking that role from setting it; the failure
 surfaces only at `apply` as a Graph 403.
- **This module does not render `accessPackageNotificationSettings` or `questions` at all.** Both are real,
 documented, PUT-payload properties, but out of this module's first-cut deep-typing scope. Do not configure
 either property on a policy managed by this module via the portal, Graph Explorer, or any other
 out-of-band path — this module's payload never includes those two keys, and their exact behavior when
 absent (vs. present-and-null) from a full PUT has not been independently re-verified in this pass.
- **`stages` is an ordered `list(object(...))`, not this module's usual keyed `map(object(...))`.** A
 deliberate deviation: stage position (stage 1 → 2 → 3 escalation sequence) is real Graph semantics, unlike
 the unordered approver/target/reviewer sets modeled as maps elsewhere in this schema.
- **`review_settings.schedule.recurrence` is a deliberately flattened, narrowed subset of Graph's
 `patternedRecurrence` type.** `firstDayOfWeek`, `index` (relative "first/last `<weekday>`" semantics), and
 `recurrenceTimeZone` are excluded from this v1 schema — see variables.tf's header comment and 🧠
 Architecture Notes.

---

## 🔑 Graph API Permissions Required

| Operation | Application permission |
|---|---|
| Create / Update (PUT) / Delete | `EntitlementManagement.ReadWrite.All` (least-privileged Entra directory role: Access package manager or Catalog owner). **AUTOMATIC assignment policies specifically require the stricter Identity Governance Administrator directory role** — a permission-tier fork not structurally enforced by the API schema, see 🧠 Architecture Notes. |
| Get / List | `EntitlementManagement.Read.All` (presumed consistent with the sibling `access-package`/`access-package-catalog` modules; not independently reverified in this authoring pass) |

All application permissions above require admin consent.

## Microsoft Graph Prerequisites

- **Graph API version:** v1.0 — no beta dependency.
- **License/SKU:** Microsoft Entra ID Governance. Automatic-assignment and access-review-enabled policies
 are specifically gated to Governance/Entra Suite licensing per current Microsoft Learn notes — confirm
 exact current SKU naming before publishing/production use, since SKU names and bundling change.
- **Admin consent:** required for the application permission above.

---

## 📁 Module Structure

```
terraform-msgraph-access-package-assignment-policy/
├── providers.tf # required_version >= 1.12.0; microsoft/msgraph pinned exactly at 0.3.0;
│ # no provider {} block
├── variables.tf # 10 deeply-typed inputs mirroring the Graph v1.0 accessPackageAssignmentPolicy
│ # resource type — 5 scalar/simple, 5 deeply-nested object schemas
├── main.tf # msgraph_resource.this (keystone, url = ".../assignmentPolicies",
│ # update_method = "PUT") — total renderer, no for_each children
├── outputs.tf # id (primary), display_name
├── README.md # this file
├──.gitignore #.terraform/, lock files, tfstate, tfvars — standard module ignores
└── examples/
 └── basic/
 └── main.tf # smallest real call — access_package_id, display_name, expiration
```

---

## ⚙️ Quick Start

```hcl
terraform {
  required_version = ">= 1.12.0"

  required_providers {
    msgraph = {
      source  = "microsoft/msgraph"
      version = "0.3.0"
    }
  }
}

# Auth, tenant, and API version are configured here, by the caller — never inside this module.
provider "msgraph" {}

module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id = module.marketing_access_package.id
  display_name      = "Marketing Campaign Access — Direct Assignment"
  description       = "Administrators assign this access package directly; no self-service requests."

  # No default is provided for expiration — an explicit choice is required.
  expiration = {
    type = "noExpiration"
  }

  # Approval defaults to required with zero stages, which Graph rejects at apply time (see
  # Troubleshooting) — this direct-assignment example opts approval off instead.
  request_approval_settings = {
    is_approval_required_for_add    = false
    is_approval_required_for_update = false
  }
}

output "assignment_policy_id" {
  value = module.assignment_policy.id
}
```

> ⚠️ Every optional nested object (`requestor_settings`, `request_approval_settings`, `review_settings`,
> `specific_allowed_targets`, `automatic_request_settings`) is rendered on **every** `apply`, in full,
> because Update is a PUT. There is no partial-update path — see ✅ Provider / Versions and 🧠 Architecture
> Notes before assuming a later `apply` that omits a field you previously set will leave it alone.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `access_package_id` | string | `access-package` module's `id` output (planned catalog entry — not yet authored) |
| `specific_allowed_targets[*].user_id`, `requestor_settings.on_behalf_requestors[*].user_id`, approver/reviewer `user_id` fields throughout `request_approval_settings` / `review_settings` | string | `user` module's `id` output (authored) |
| `specific_allowed_targets[*].group_id`, `requestor_settings.on_behalf_requestors[*].group_id`, approver/reviewer `group_id` fields throughout `request_approval_settings` / `review_settings` | string | `group` module's `id` output (authored) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Graph object id (GUID) of the accessPackageAssignmentPolicy — **primary output** | Any future consumer needing to reference this specific policy by id (e.g. a reporting/audit module, or an `accessPackageAssignmentRequest`-modeling module — not present in this catalog as of this module's authoring) |
| `display_name` | The policy's `displayName`, as provided to this module | Callers needing a human-readable label for logs, notifications, or downstream naming |

---

## 📚 Example Library

<details>
<summary><strong>1 · Minimal required call — direct assignment, no approval</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id = module.marketing_access_package.id
  display_name      = "Marketing Campaign Access — Direct Assignment"

  expiration = {
    type = "noExpiration"
  }

  request_approval_settings = {
    is_approval_required_for_add    = false
    is_approval_required_for_update = false
  }
}
```

> ℹ️ Every other input is left at its secure default: `allowed_target_scope = "notSpecified"` (no one
> in scope until widened), every `requestor_settings` boolean `false` (no self-service).

</details>

<details>
<summary><strong>2 · Explicit secure defaults spelled out</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.marketing_access_package.id
  display_name         = "Marketing Campaign Access"
  allowed_target_scope = "notSpecified"

  expiration = {
    type = "noExpiration"
  }

  requestor_settings = {
    allow_custom_assignment_schedule             = false
    enable_on_behalf_requestors_to_add_access    = false
    enable_on_behalf_requestors_to_remove_access = false
    enable_on_behalf_requestors_to_update_access = false
    enable_targets_to_self_add_access            = false
    enable_targets_to_self_remove_access         = false
    enable_targets_to_self_update_access         = false
  }

  request_approval_settings = {
    is_approval_required_for_add        = true
    is_approval_required_for_update     = true
    is_requestor_justification_required = true
  }
}
```

> ⚠️ This example is **invalid as written** — `is_approval_required_for_add = true` with zero `stages`
> fails this module's own `validation {}` block (an approval-required policy needs at least one approver).
> Shown here purely to spell out the literal default values; see Example 4 for a working approval policy.

</details>

<details>
<summary><strong>3 · Self-service request-based policy — no approval required</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.contractor_tools_package.id
  display_name         = "Contractor Tools — Self Service"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_targets_to_self_add_access    = true
    enable_targets_to_self_remove_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add    = false
    is_approval_required_for_update = false
  }

  expiration = {
    type     = "afterDuration"
    duration = "P90D"
  }
}
```

> 💡 `allowed_target_scope = "allMemberUsers"` widens the pool of who can be assigned; combined with
> `enable_targets_to_self_add_access = true`, any member user in scope can request this package without
> waiting for an approver.

</details>

<details>
<summary><strong>4 · Single-stage approval — a specific user as approver</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.finance_reporting_package.id
  display_name         = "Finance Reporting — Manager Approval"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add = true
    stages = [
      {
        primary_approvers = {
          finance_director = {
            type    = "singleUser"
            user_id = module.finance_director_user.id
          }
        }
      }
    ]
  }

  expiration = {
    type     = "afterDuration"
    duration = "P180D"
  }
}
```

</details>

<details>
<summary><strong>5 · Single-stage approval — a group's members as approvers</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.dev_tools_package.id
  display_name         = "Developer Tools — Team Lead Approval"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add = true
    stages = [
      {
        primary_approvers = {
          team_leads = {
            type     = "groupMembers"
            group_id = module.team_leads_group.id
          }
        }
      }
    ]
  }

  expiration = {
    type = "noExpiration"
  }
}
```

</details>

<details>
<summary><strong>6 · Two-stage approval with escalation</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.privileged_tools_package.id
  display_name         = "Privileged Tools — Two-Stage Approval"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add        = true
    is_requestor_justification_required = true
    stages = [
      {
        # Stage 1 — the requestor's manager, with a fallback in case they have none.
        primary_approvers = {
          manager = { type = "requestorManager" }
        }
        fallback_primary_approvers = {
          it_helpdesk = { type = "groupMembers", group_id = module.it_helpdesk_group.id }
        }
        duration_before_automatic_denial = "P7D"
      },
      {
        # Stage 2 — security review, with escalation if unanswered.
        primary_approvers = {
          security_reviewer = { type = "singleUser", user_id = module.security_reviewer_user.id }
        }
        is_escalation_enabled      = true
        escalation_approvers       = { security_lead = { type = "singleUser", user_id = module.security_lead_user.id } }
        duration_before_escalation = "P3D"
      },
    ]
  }

  expiration = {
    type     = "afterDuration"
    duration = "P30D"
  }
}
```

> ⚠️ `is_escalation_enabled = true` in stage 2 is not cross-validated against `escalation_approvers` being
> non-empty by this module's type system — see 🧪 Testing. Here they are set together correctly.

</details>

<details>
<summary><strong>7 · Approval stage using sponsor approver kinds (connected-organization requests)</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.partner_portal_package.id
  display_name         = "Partner Portal — Connected Organization Access"
  allowed_target_scope = "allConfiguredConnectedOrganizationUsers"

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add = true
    stages = [
      {
        # internalSponsors / externalSponsors carry no id fields of their own (Graph documents them
        # with no writable properties) — always paired with a concrete fallback per Microsoft Learn's
        # own guidance, in case the connected organization has no sponsor configured.
        primary_approvers = {
          internal_sponsor = { type = "internalSponsors" }
        }
        fallback_primary_approvers = {
          partnerships_team = { type = "groupMembers", group_id = module.partnerships_team_group.id }
        }
      }
    ]
  }

  expiration = {
    type     = "afterDuration"
    duration = "P60D"
  }
}
```

</details>

<details>
<summary><strong>8 · Automatic assignment policy</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.all_employees_baseline_package.id
  display_name         = "All-Employees Baseline — Automatic"
  allowed_target_scope = "allMemberUsers"

  automatic_request_settings = {
    request_access_for_allowed_targets               = true
    remove_access_when_target_leaves_allowed_targets = true
    grace_period_before_access_removal               = "P7D"
  }

  expiration = {
    type = "noExpiration"
  }
}
```

> 🔒 **Permission-tier fork:** provisioning an AUTOMATIC assignment policy like this one requires the
> calling principal to hold the **Identity Governance Administrator** directory role — stricter than the
> Access package manager / Catalog owner roles sufficient for the request-based examples above. This is not
> enforced anywhere in Graph's schema or this module's type system; a caller lacking that role gets a Graph
> 403 only at `apply`. See 🧠 Architecture Notes.

</details>

<details>
<summary><strong>9 · Access reviews enabled — quarterly recurrence</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.finance_reporting_package.id
  display_name         = "Finance Reporting — Reviewed Quarterly"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add = true
    stages = [
      { primary_approvers = { finance_director = { type = "singleUser", user_id = module.finance_director_user.id } } }
    ]
  }

  review_settings = {
    is_enabled          = true
    expiration_behavior = "removeAccess"
    primary_reviewers = {
      finance_director = { type = "singleUser", user_id = module.finance_director_user.id }
    }
    schedule = {
      start_date_time = "2027-01-01T00:00:00Z"
      recurrence = {
        pattern_type = "absoluteMonthly"
        interval     = 3
        day_of_month = 1
      }
    }
  }

  expiration = {
    type = "noExpiration"
  }
}
```

> 💡 `expiration_behavior = "removeAccess"` is an explicit opt-in — this module's default is `"keepAccess"`,
> since inventing a stricter default than Graph's own enum would itself be an undocumented behavior change
> (see variables.tf's `review_settings` description).

</details>

<details>
<summary><strong>10 · Self-review enabled (no separate reviewer required)</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.low_risk_tools_package.id
  display_name         = "Low-Risk Tools — Self-Attested Review"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add    = false
    is_approval_required_for_update = false
  }

  review_settings = {
    is_enabled     = true
    is_self_review = true
    schedule = {
      start_date_time = "2027-01-01T00:00:00Z"
      recurrence = {
        pattern_type = "absoluteYearly"
        interval     = 1
        day_of_month = 1
        month        = 1
      }
    }
  }

  expiration = {
    type = "noExpiration"
  }
}
```

</details>

<details>
<summary><strong>11 · Expiration variant — a fixed calendar date</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.conference_2027_package.id
  display_name         = "Conference 2027 Access — Expires After the Event"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add    = false
    is_approval_required_for_update = false
  }

  expiration = {
    type          = "afterDateTime"
    end_date_time = "2027-06-15T00:00:00Z"
  }
}
```

> ⚠️ `end_date_time` and `duration` are mutually exclusive — this module's `validation {}` block rejects
> setting both at `plan` time (Microsoft Graph `expirationPattern` resource type).

</details>

<details>
<summary><strong>12 · Restricting who can be assigned — specific users and a group</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.executive_dashboard_package.id
  display_name         = "Executive Dashboard — Named Individuals Only"
  allowed_target_scope = "specificDirectoryUsers"

  specific_allowed_targets = {
    cfo         = { type = "singleUser", user_id = module.cfo_user.id }
    coo         = { type = "singleUser", user_id = module.coo_user.id }
    exec_assist = { type = "groupMembers", group_id = module.executive_assistants_group.id }
  }

  request_approval_settings = {
    is_approval_required_for_add    = false
    is_approval_required_for_update = false
  }

  expiration = {
    type = "noExpiration"
  }
}
```

> 💡 `allowed_target_scope = "specificDirectoryUsers"` combined with `specific_allowed_targets` narrows
> assignment to exactly the named principals — an admin (or an automatic policy) still assigns them; this
> combination alone does not enable self-service.

</details>

<details>
<summary><strong>13 · On-behalf-of requesting enabled (HR/IT provisioning on a user's behalf)</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.new_hire_bundle_package.id
  display_name         = "New Hire Bundle — HR Provisioned"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    enable_on_behalf_requestors_to_add_access = true
    on_behalf_requestors = {
      hr_onboarding_team = { type = "groupMembers", group_id = module.hr_onboarding_group.id }
    }
  }

  request_approval_settings = {
    is_approval_required_for_add    = false
    is_approval_required_for_update = false
  }

  expiration = {
    type     = "afterDuration"
    duration = "P365D"
  }
}
```

</details>

<details>
<summary><strong>14 · Custom assignment schedule permitted, longer justification-required approval</strong></summary>

```hcl
module "assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.contractor_extended_package.id
  display_name         = "Contractor Extended Access — Custom Schedule"
  allowed_target_scope = "allMemberUsers"

  requestor_settings = {
    allow_custom_assignment_schedule  = true
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add        = true
    is_requestor_justification_required = true
    stages = [
      {
        is_approver_justification_required = true
        primary_approvers = {
          contract_manager = { type = "singleUser", user_id = module.contract_manager_user.id }
        }
      }
    ]
  }

  expiration = {
    type     = "afterDuration"
    duration = "P180D"
  }
}
```

</details>

<details>
<summary><strong>15 · 🏗️ End-to-end composition — access package + assignment policy + user + group</strong></summary>

Wires a sibling `access-package` module's output into this module's `access_package_id`, and `user` /
`group` module outputs into the approval stage and self-service scope — the same `Consumes`/`Emits` chain
pattern demonstrated in this suite's worked cross-module composition example.

```hcl
module "engineering_tools_package" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package.git?ref=v1.0.0"

  display_name = "Engineering Tools"
  description  = "Access to internal engineering tooling and repositories."
  catalog_id   = module.engineering_catalog.id
}

module "engineering_lead" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-user.git?ref=v1.0.0"

  display_name        = "Priya Shah"
  user_principal_name = "PriyaS@contoso.com"
  mail_nickname       = "PriyaS"
}

module "engineering_group" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-group.git?ref=v1.0.0"

  display_name  = "Engineering"
  mail_nickname = "engineering"
}

module "engineering_tools_assignment_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"

  access_package_id    = module.engineering_tools_package.id
  display_name         = "Engineering Tools — Team Self-Service with Lead Approval"
  allowed_target_scope = "specificDirectoryUsers"

  specific_allowed_targets = {
    engineering_team = { type = "groupMembers", group_id = module.engineering_group.id }
  }

  requestor_settings = {
    enable_targets_to_self_add_access = true
  }

  request_approval_settings = {
    is_approval_required_for_add = true
    stages = [
      {
        primary_approvers = {
          engineering_lead = { type = "singleUser", user_id = module.engineering_lead.id }
        }
      }
    ]
  }

  review_settings = {
    is_enabled = true
    primary_reviewers = {
      engineering_lead = { type = "singleUser", user_id = module.engineering_lead.id }
    }
    schedule = {
      start_date_time = "2027-01-01T00:00:00Z"
      recurrence = {
        pattern_type = "absoluteMonthly"
        interval     = 6
        day_of_month = 1
      }
    }
  }

  expiration = {
    type     = "afterDuration"
    duration = "P180D"
  }
}
```

Terraform's own dependency graph enforces the correct ordering here without any explicit `depends_on`:
`access_package_id`, `specific_allowed_targets.engineering_team.group_id`, and the two
`primary_approvers[*].user_id` values are all real output references, so the assignment policy is never
attempted before the access package, group, or user exist — and if the group is ever destroyed and
recreated (its `mail_nickname` changed, forcing replacement), the policy's next `plan` correctly shows it
needs to pick up the new id.

</details>

---

## 📥 Inputs

**Grouped summary**

| Group | Variables |
|---|---|
| Required at create | `access_package_id`, `display_name`, `expiration` (no Terraform-level default) |
| Basic / scope | `description`, `allowed_target_scope` |
| Targeting | `specific_allowed_targets` |
| Auto-assignment | `automatic_request_settings` |
| Requesting | `requestor_settings` |
| Approval | `request_approval_settings` |
| Access review | `review_settings` |

<details>
<summary><strong>Full variable reference (10 inputs)</strong></summary>

| Variable | Type | Default | Validation | Graph property |
|---|---|---|---|---|
| `access_package_id` | `string` | — (required) | Non-empty | `accessPackage.id` |
| `display_name` | `string` | — (required) | Non-empty | `displayName` |
| `description` | `string` | `null` | none | `description` |
| `allowed_target_scope` | `string` | `"notSpecified"` | One of the 10 confirmed Create-page enum values | `allowedTargetScope` |
| `specific_allowed_targets` | `map(object({ type, user_id, group_id }))` | `{}` | `type` in `singleUser`\|`groupMembers`; matching id field set | `specificAllowedTargets` (subjectSet collection) |
| `automatic_request_settings` | `object({ request_access_for_allowed_targets, remove_access_when_target_leaves_allowed_targets, grace_period_before_access_removal })` | `null` | — | `automaticRequestSettings` |
| `expiration` | `object({ type, end_date_time, duration })` | — (required) | `type` in 4-value enum; `duration`/`end_date_time` mutually exclusive; required field per `type` | `expiration` (expirationPattern) |
| `requestor_settings` | `object({ 7 booleans, on_behalf_requestors })` | `{}` (every nested field secure-defaults) | `on_behalf_requestors[*].type` in `singleUser`\|`groupMembers`; matching id field set | `requestorSettings` |
| `request_approval_settings` | `object({ 3 booleans, stages (ordered list) })` | `{}` | `stages` ≤ 3; `stages[*].approver_information_visibility` in 4-value enum; approval-required ⇒ ≥1 stage; every approver's `type` in 6-value enum with matching id field | `requestApprovalSettings` |
| `review_settings` | `object({ 5 fields, reviewers, schedule })` | `{}` | `expiration_behavior` in 4-value enum; reviewer `type` in `singleUser`\|`groupMembers`; `schedule.recurrence.pattern_type`/`range_type` enums | `reviewSettings` |

**Nested object shapes** (abbreviated; see `variables.tf` for full description heredocs and all
`validation {}` blocks):

```hcl
specific_allowed_targets = optional(map(object({
 type = string # "singleUser" | "groupMembers"
 user_id = optional(string) # set when type = "singleUser"
 group_id = optional(string) # set when type = "groupMembers"
})), {})

automatic_request_settings = optional(object({
 request_access_for_allowed_targets = optional(bool, true)
 remove_access_when_target_leaves_allowed_targets = optional(bool, true)
 grace_period_before_access_removal = optional(string) # ISO 8601 duration
})) # whole object defaults to null — PRESENCE signals an automatic policy

expiration = object({
 type = string # notSpecified | noExpiration | afterDateTime | afterDuration
 end_date_time = optional(string) # ISO 8601 / RFC 3339 — set only when type = afterDateTime
 duration = optional(string) # ISO 8601 duration — set only when type = afterDuration
})

requestor_settings = optional(object({
 allow_custom_assignment_schedule = optional(bool, false)
 enable_on_behalf_requestors_to_add_access = optional(bool, false)
 enable_on_behalf_requestors_to_remove_access = optional(bool, false)
 enable_on_behalf_requestors_to_update_access = optional(bool, false)
 enable_targets_to_self_add_access = optional(bool, false)
 enable_targets_to_self_remove_access = optional(bool, false)
 enable_targets_to_self_update_access = optional(bool, false)
 on_behalf_requestors = optional(map(object({
 type = string # "singleUser" | "groupMembers"
 user_id = optional(string)
 group_id = optional(string)
 })), {})
}), {})

request_approval_settings = optional(object({
 is_approval_required_for_add = optional(bool, true)
 is_approval_required_for_update = optional(bool, true)
 is_requestor_justification_required = optional(bool, true)
 stages = optional(list(object({ # ORDERED — at most 3 elements
 approver_information_visibility = optional(string, "default") # default|notVisible|visible|unknownFutureValue
 duration_before_automatic_denial = optional(string) # ISO 8601 duration
 duration_before_escalation = optional(string) # ISO 8601 duration
 is_approver_justification_required = optional(bool, false)
 is_escalation_enabled = optional(bool, false)
 primary_approvers = optional(map(object({ # type: singleUser|groupMembers|requestorManager|
 type = string # internalSponsors|externalSponsors|targetUserSponsors
 user_id = optional(string)
 group_id = optional(string)
 manager_level = optional(number) # requestorManager only, 1 or 2
 })), {})
 escalation_approvers = optional(map(object({... })), {}) # same shape as primary_approvers
 fallback_primary_approvers = optional(map(object({... })), {})
 fallback_escalation_approvers = optional(map(object({... })), {})
 })), [])
}), {})

review_settings = optional(object({
 is_enabled = optional(bool, false)
 is_recommendation_enabled = optional(bool, true)
 is_reviewer_justification_required = optional(bool, true)
 is_self_review = optional(bool, false)
 expiration_behavior = optional(string, "keepAccess") # keepAccess|removeAccess|acceptAccessRecommendation|unknownFutureValue
 primary_reviewers = optional(map(object({ type = string, user_id = optional(string), group_id = optional(string) })), {})
 fallback_reviewers = optional(map(object({ type = string, user_id = optional(string), group_id = optional(string) })), {})
 schedule = optional(object({
 start_date_time = optional(string) # ISO 8601 / RFC 3339
 recurrence = optional(object({
 pattern_type = optional(string, "absoluteMonthly") # daily|weekly|absoluteMonthly|relativeMonthly|absoluteYearly|relativeYearly
 interval = optional(number, 1)
 days_of_week = optional(list(string), [])
 day_of_month = optional(number)
 month = optional(number)
 range_type = optional(string, "noEnd") # endDate|noEnd|numbered
 end_date = optional(string)
 number_of_occurrences = optional(number)
 }))
 }))
}), {})
```

**Deliberately excluded from this schema** (see `variables.tf`'s header comment and this module's
embedded design record's "Design decisions" section): `allDirectoryAgentIdentities` (confirmed absent from the Create
page's enum), `accessPackageNotificationSettings` and `questions` (real PUT-payload properties, out of this
first-cut deep-typing scope), `customExtensionStageSettings` (not confirmed as writable in this pass),
`createdDateTime`/`modifiedDateTime`/`id`/`catalog` (read-only), and `reviewSettings.schedule.recurrence`'s
`firstDayOfWeek`/`index`/`recurrenceTimeZone`.

</details>

---

## 🧾 Outputs

| Output | Description | Sensitive / excluded? |
|---|---|---|
| `id` | Graph object id (GUID) of the accessPackageAssignmentPolicy — **primary output** | No |
| `display_name` | The policy's `displayName`, as provided to this module | No |

This entity carries no credential-bearing properties — no output is excluded for secrecy reasons; the
output set is simply narrow because this module's primary contract value is the policy `id` itself.

---

## 🧠 Architecture Notes

- **⚠️ Update is a Graph `PUT` (full-object replace), not a `PATCH` — restated here because it governs how
 `main.tf` is structured, not just a footnote.** `main.tf`'s `locals` block renders every nested collection
 (`specificAllowedTargets`, `onBehalfRequestors`, each stage's four approver lists, `primaryReviewers`,
 `fallbackReviewers`) via `for` expressions that always produce a real list — `[]` when empty, never
 omitted — and every optional nested object (`automaticRequestSettings`, `reviewSettings.schedule`,
 `schedule.recurrence`) resolves to an explicit `null` when the caller didn't set it, never a
 conditionally-absent key. This is the module's only defense against silently clearing a previously-set
 field on a later `apply` — there is no partial-update path to fall back on for this entity.
- **`stages` is intentionally a `list`, breaking this module's own "prefer a keyed map" convention.** Every
 other nested collection in this schema (`specific_allowed_targets`, `on_behalf_requestors`, the four
 approver maps inside each stage, `primary_reviewers`, `fallback_reviewers`) is a `map(object(...))` keyed
 by a caller-chosen stable string, so adding/removing one entry doesn't reorder the others in the rendered
 `body`. `stages` breaks that pattern deliberately: Graph's own documentation ("the one, two or three
 elements of this collection define each of the stages of approval") makes stage *position* load-bearing —
 stage 1's escalation flows into stage 2, not the reverse — so an ordered `list` more accurately mirrors
 the real Graph semantics than a position-erasing keyed map would.
- **The approver-subtype renderer in `main.tf`'s `locals` block is repeated four times per stage** (once
 each for `primaryApprovers`, `escalationApprovers`, `fallbackPrimaryApprovers`,
 `fallbackEscalationApprovers`) rather than factored into a shared helper — Terraform has no user-defined
 function construct to factor a six-way `@odata.type` ternary chain into. This is accepted, visible
 duplication, not an oversight.
- **`accessPackage.id` is documented-immutable but not force-new-enforced in Terraform.** The generic
 `msgraph_resource` has no per-field ForceNew concept; a changed `access_package_id` is attempted as an
 in-place PUT and expected to fail at `apply`, consistent with how this catalog handles every other
 confirmed-immutable property.
- **`review_settings.schedule.recurrence` reuses `schedule.start_date_time` for the underlying
 `recurrenceRange.startDate`** (a Graph-documented Required field) rather than exposing a second, redundant
 start-date variable — a deliberate simplification, since a review schedule and its own recurrence range
 naturally share one starting point in every case this module supports.
- **`for_each`, never `count`**, is the pattern every nested collection in this schema uses (via `for`
 expressions over `map(object(...))` values) — even though this module has no separate `for_each`-driven
 Terraform *resources* (a single keystone, per this module's authoring instructions), keying by a stable
 map key still avoids reordering unrelated entries when one target/approver/reviewer is added or removed.

---

## 🧱 Design Principles

| Concern | Secure default in this module | Opt-out (caller must be explicit) |
|---|---|---|
| Who is in scope (`allowedTargetScope`) | `allowed_target_scope` defaults to `"notSpecified"` — the most restrictive documented value; no one can be assigned until widened | Caller sets `allowed_target_scope` to one of the nine broader values |
| Self-service requesting | Every `requestor_settings` boolean (`enable_targets_to_self_*`, `enable_on_behalf_requestors_to_*`, `allow_custom_assignment_schedule`) defaults `false` | Caller sets the relevant boolean(s) to `true` explicitly |
| Approval requirement | `request_approval_settings.is_approval_required_for_add` / `..._update` default `true`, `is_requestor_justification_required` defaults `true` | Caller sets both `is_approval_required_for_add`/`..._update` to `false` explicitly (and this module's `validation {}` then no longer requires `stages` to be non-empty) |
| Access reviews | `review_settings.is_enabled` defaults `false` — no periodic reviews required | Caller sets `review_settings.is_enabled = true` and configures reviewers/schedule |
| Review expiration behavior | `review_settings.expiration_behavior` defaults `"keepAccess"` — Graph's own enum member, not an invented stricter default | Caller sets `expiration_behavior = "removeAccess"` explicitly for a stricter governance posture |
| Automatic assignment | `automatic_request_settings` defaults `null` — this is a request-based policy unless the caller deliberately opts in | Caller sets `automatic_request_settings` to a real object (even `{}`) |
| Expiration | No Terraform-level default at all — the caller must choose a posture explicitly, since neither "always expires" nor "never expires" is unambiguously the safer choice | N/A — always an explicit, required input |
| Sensitive outputs | This entity carries no credential-bearing properties | N/A — nothing to exclude |

---

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin every real consumption of this module to an explicit tag, never a branch:

```hcl
source = "git::https://github.com/microsoftexpert/terraform-msgraph-access-package-assignment-policy.git?ref=v1.0.0"
```

---

## 🧪 Testing

`terraform validate` and `terraform fmt -check` prove the offline contract: `access_package_id` and
`display_name` are non-empty, `allowed_target_scope`/`expiration.type`/`review_settings.expiration_behavior`/
every approver and reviewer `type` are restricted to their documented closed enums, `stages` is capped at 3
elements, an approval-required policy is rejected at `plan` time if it has zero stages, every polymorphic
subject entry (`singleUser`/`groupMembers`/`requestorManager`/`internalSponsors`/`externalSponsors`/
`targetUserSponsors`) carries the id field matching its own `type` and no other, and `expiration`'s
`duration`/`end_date_time` are mutually exclusive.

**What this cannot catch:** `msgraph_resource.this`'s `body` argument is a generic map from the provider's
own perspective — the provider does not know what an `accessPackageAssignmentPolicy` is. Concretely, in
this module:

- **The PUT-full-replace behavior itself is entirely an apply-time concern.** `validate`/`plan` confirm the
 *shape* of every apply's payload is complete and well-typed; neither can detect that a caller's mental
 model is "this apply only changes one field" when the actual Graph call always replaces the whole object.
 There is no static check that can catch a human's incorrect assumption about update semantics — only this
 README, `variables.tf`'s comments, and `main.tf`'s header comment stand between a caller and a
 silently-cleared field.
- `is_escalation_enabled = true` with an empty `escalation_approvers` map passes `plan` cleanly — Graph is
 expected to reject this combination (escalation enabled with no one to escalate to) only at `apply`.
- `automatic_request_settings` set by a caller whose application lacks the Identity Governance Administrator
 directory role passes `plan` cleanly and fails only at `apply` with a Graph 403 — this permission-tier fork
 is not structurally enforced anywhere in this module's type system.
- `access_package_id` referencing a real-looking but nonexistent or already-deleted access package id passes
 `plan` cleanly (this module's `validation {}` only checks non-emptiness) and fails only at `apply` with a
 Graph 404/400 — confirming the id resolves to a real, existing access package requires a live tenant
 lookup this authoring pass does not perform.
- `expiration.duration` / `end_date_time` values that are syntactically valid ISO 8601 but semantically
 nonsensical (e.g. a `duration` of `"P0D"`, or an `end_date_time` already in the past) pass `plan` cleanly
 and are rejected, if at all, only at `apply`.

This module's `object` typing and `validation {}` blocks are the only thing standing between the caller
and a Graph 400/403/404 error at apply time for anything beyond these categories.

---

## 💬 Example Output

```
$ terraform output
id = "8f14e45f-ceea-467e-9b83-5e75e5f8b4b9"
display_name = "Engineering Tools — Team Self-Service with Lead Approval"
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| A field you didn't touch this apply (e.g. `review_settings`, an approval `stage`, `automatic_request_settings`) comes back empty/default after `apply` | **Update is a Graph PUT, full-object replace** — if that field's Terraform variable value resolved to `null`/empty on this apply (e.g. you passed a fresh `terraform apply -target` invocation, a variable file that dropped a previously-set block, or a caller-side merge that lost a key), the PUT sent the empty value, and Graph accepted it as the new complete state | Always pass the full, current variable set on every apply — never assume a partial invocation is safe. Compare your applied `.tfvars`/module call against the previous one before applying if a field appears to have reset |
| `apply` fails on create/update with a 403 on an automatic-assignment policy | The calling principal holds `EntitlementManagement.ReadWrite.All` but not the stricter **Identity Governance Administrator** directory role automatic policies specifically require | Assign the calling app/service principal the Identity Governance Administrator role, or switch to a request-based policy (`automatic_request_settings = null`) if automatic assignment isn't actually required |
| `plan` succeeds but `apply` fails with a 400 referencing `stages`/approvers | `is_approval_required_for_add`/`..._update` is `true` with an empty or misconfigured `stages` list — this module's `validation {}` catches the fully-empty case at `plan`, but a stage with `is_escalation_enabled = true` and empty `escalation_approvers` (or similar under-populated combinations) is not statically caught | Confirm every stage that enables escalation also populates its escalation approver map; confirm every `requestorManager`/`internalSponsors`/`externalSponsors`/`targetUserSponsors` approver entry is paired with a concrete fallback per Microsoft Learn's own guidance |
| `apply` fails with a 400/404 referencing `accessPackage` | `access_package_id` does not resolve to an existing, accessible access package — this module's `validation {}` only checks the string is non-empty, not that it resolves to a real tenant object | Confirm the id via a live Graph lookup (Graph Explorer or `az rest`) before applying, or ensure the sibling `access-package` module instance producing this id has actually been applied first |
| `apply` fails attempting to change `access_package_id` on an existing policy | `accessPackage.id` is documented-immutable; there is no supported Graph path to reassign an existing policy to a different package | Create a new assignment policy instead of attempting to repoint an existing one; remove the old policy separately if it's no longer needed |
| A just-created policy isn't immediately visible in a dependent read (e.g. a data source lookup right after `apply`) | Graph's Entitlement Management write path is not always immediately read-consistent | Re-run `plan`/`apply`, or add an explicit wait/retry in the consuming module rather than assuming instant consistency |

---

## 🔗 Related Docs

- Graph API reference — `accessPackageAssignmentPolicy` resource type: https://learn.microsoft.com/graph/api/resources/accesspackageassignmentpolicy?view=graph-rest-1.0
- Graph API reference — create assignmentPolicies: https://learn.microsoft.com/graph/api/entitlementmanagement-post-assignmentpolicies?view=graph-rest-1.0
- Graph API reference — update accessPackageAssignmentPolicy (confirms the `PUT` HTTP method): https://learn.microsoft.com/graph/api/accesspackageassignmentpolicy-update?view=graph-rest-1.0
- Graph API reference — `expirationPattern` resource type: https://learn.microsoft.com/graph/api/resources/expirationpattern?view=graph-rest-1.0
- Graph API reference — `accessPackageAssignmentRequestorSettings`: https://learn.microsoft.com/graph/api/resources/accesspackageassignmentrequestorsettings?view=graph-rest-1.0
- Graph API reference — `accessPackageAssignmentApprovalSettings` / `accessPackageApprovalStage`: https://learn.microsoft.com/graph/api/resources/accesspackageassignmentapprovalsettings?view=graph-rest-1.0, https://learn.microsoft.com/graph/api/resources/accesspackageapprovalstage?view=graph-rest-1.0
- Graph API reference — `accessPackageAssignmentReviewSettings`: https://learn.microsoft.com/graph/api/resources/accesspackageassignmentreviewsettings?view=graph-rest-1.0
- Graph API reference — `entitlementManagementSchedule` / `patternedRecurrence`: https://learn.microsoft.com/graph/api/resources/entitlementmanagementschedule?view=graph-rest-1.0
- Provider docs — `microsoft/msgraph` 0.3.0: https://registry.terraform.io/providers/microsoft/msgraph/0.3.0/docs
- Sibling modules — `terraform-msgraph-access-package` (planned), `terraform-msgraph-user`, `terraform-msgraph-group`
- This module's design record — this module's embedded lightweight SCOPE.md (a standalone `SCOPE.md` file
 has not yet been promoted out of it as of this README)
