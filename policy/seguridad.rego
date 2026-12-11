# Seguridad minima que nunca se salta
package seguridad

import data.lib
import rego.v1

deny contains msg if {
	some r in lib.de_tipo("aws_db_instance")
	r.change.after.publicly_accessible == true
	msg := sprintf("%s: la base de datos no puede ser publica", [r.address])
}

deny contains msg if {
	some r in lib.de_tipo("aws_db_instance")
	r.change.after.storage_encrypted != true
	msg := sprintf("%s: la base de datos debe estar cifrada", [r.address])
}

bloqueos := {"block_public_acls", "block_public_policy", "ignore_public_acls", "restrict_public_buckets"}

deny contains msg if {
	some r in lib.de_tipo("aws_s3_bucket_public_access_block")
	some campo in bloqueos
	r.change.after[campo] != true
	msg := sprintf("%s: %s debe ser true (bucket privado)", [r.address, campo])
}

# El ALB solo lo alcanza el VPC Link, nunca internet
deny contains msg if {
	some r in lib.de_tipo("aws_lb")
	r.change.after.internal != true
	msg := sprintf("%s: el balanceador debe ser interno", [r.address])
}

# Nadie entra directo desde internet
deny contains msg if {
	some r in lib.de_tipo("aws_vpc_security_group_ingress_rule")
	r.change.after.cidr_ipv4 == "0.0.0.0/0"
	msg := sprintf("%s: regla de entrada abierta a 0.0.0.0/0", [r.address])
}

deny contains msg if {
	some r in lib.de_tipo("aws_vpc_security_group_ingress_rule")
	r.change.after.cidr_ipv6 == "::/0"
	msg := sprintf("%s: regla de entrada abierta a ::/0", [r.address])
}