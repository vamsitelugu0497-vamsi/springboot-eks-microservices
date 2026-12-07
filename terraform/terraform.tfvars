
aws_region   = "us-east-1"
environment  = "dev"
cluster_name = "springboot-eks-cluster"
vpc_cidr     = "10.0.0.0/16"

kms_key_arn = "arn:aws:kms:us-east-1:078038151471:key/2ee9caaf-07b7-4b4a-9ff8-a07fd0d1a6da"

node_instance_types = ["m6i.large"]
node_desired_size   = 3
node_min_size       = 2
node_max_size       = 6

ci_cd_trusted_principal_arn = "arn:aws:iam::078038151471:role/jenkins-instance-role"

rds_monitoring_role_arn = "arn:aws:iam::078038151471:role/rds-monitoring-role"

