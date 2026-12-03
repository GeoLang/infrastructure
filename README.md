# GeoLang AWS infrastructure

Terraform for GeoLang on AWS. It runs ECS Fargate services behind CloudFront
and an Application Load Balancer and uses Aurora PostgreSQL with PostGIS.

## Deployment profiles

| Profile | Use |
| --- | --- |
| [Platform](profiles/platform.tfvars) | Full AWS stack. Collecta and speech run through the source Compose stack. |
| [Preview](profiles/preview.tfvars) | Smaller hosted subset. Its desired task count is currently zero. |
| [Minimal](profiles/minimal.tfvars) | Four tasks without a database. |

## Deploy

Read the [deployment sequence](docs/reference.md#deployment-sequence) before the
first apply. Terraform creates the infrastructure. Image publication, runtime
secret values and spatial data have their own steps.

After [configuring access and initializing Terraform](docs/reference.md#deployment-sequence),
review the preview's planned resources and task counts:

```sh
terraform plan -var-file=profiles/preview.tfvars
```

## Documentation

- [Deployment profiles and sizing](docs/reference.md#full-platform)
- [Image publication](docs/reference.md#image-build-map) and [runtime secrets](docs/reference.md#runtime-secrets)
- [Preview operations](docs/reference.md#scaling-the-preview-up-and-down) and [service redeploys](docs/reference.md#redeploying-a-service-after-a-change)
- [Storage](docs/reference.md#databases-and-storage), [routing](docs/reference.md#routing) and [validation](docs/reference.md#validation)
