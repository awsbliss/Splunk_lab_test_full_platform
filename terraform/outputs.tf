output "node1_public_ip" {
  value = aws_instance.node1_core.public_ip
}

output "node2_public_ip" {
  value = aws_instance.node2_sandboxes.public_ip
}

output "instance_ids" {
  value = "${aws_instance.node1_core.id} ${aws_instance.node2_sandboxes.id} ${aws_instance.node3_forwarder.id}"
}

