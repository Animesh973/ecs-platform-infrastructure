output "golden_ami_id" {
  description = "AMI ID produced by the Golden AMI Image Builder"
  value       = tolist(tolist(aws_imagebuilder_image.golden.output_resources)[0].amis)[0].image
}

output "image_pipeline_arn" {
  description = "ARN of the automated Golden AMI Image Builder pipeline"
  value       = aws_imagebuilder_image_pipeline.golden.arn
}
