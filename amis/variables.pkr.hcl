variable "owner" {
  type        = string
  description = "Owner tag to which the artifacts belong"
  default     = "haymann"
}

variable "aws_region" {
  type        = string
  description = "AWS Region for image"
  default     = "ap-northeast-3"
}
variable "aws_instance_type" {
  type        = string
  description = "Instance Type for Image"
  default     = "t2.small"
}
