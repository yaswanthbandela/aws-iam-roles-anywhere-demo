variable "aws_region" {
  type        = string
  description = "AWS Region to deploy resources into"
  default     = "us-east-1"
}

variable "environment" {
  type        = string
  description = "Deployment environment name (e.g., dev, prod)"
  default     = "dev"
}

variable "project_name" {
  type        = string
  description = "Project name used as a prefix for resources"
  default     = "roles-anywhere-demo"
}

variable "trust_anchor_name" {
  type        = string
  description = "Name of the IAM Roles Anywhere Trust Anchor"
  default     = "demo-trust-anchor"
}

variable "profile_name" {
  type        = string
  description = "Name of the IAM Roles Anywhere Profile"
  default     = "demo-profile"
}

variable "role_name" {
  type        = string
  description = "Name of the IAM Role assumed by the external workload"
  default     = "demo-roles-anywhere-s3-role"
}

variable "trust_anchor_ca_cert_path" {
  type        = string
  description = "Local path to the CA root certificate PEM file"
  default     = "../certs/ca/ca.crt"
}
