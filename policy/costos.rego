# Limites de costo que salen del diseno
package costos

import data.lib
import rego.v1

clases_bd_permitidas := {"db.t4g.micro"}

deny contains msg if {
	some r in lib.de_tipo("aws_db_instance")
	clase := r.change.after.instance_class
	not clase in clases_bd_permitidas
	msg := sprintf("%s: la base de datos es %s y el diseno usa db.t4g.micro", [r.address, clase])
}

# Cada tarea de Fargate
deny contains msg if {
	some r in lib.de_tipo("aws_ecs_task_definition")
	to_number(r.change.after.cpu) > 1024
	msg := sprintf("%s: cpu %s es mas de 1024 (1 vCPU)", [r.address, r.change.after.cpu])
}

deny contains msg if {
	some r in lib.de_tipo("aws_ecs_task_definition")
	to_number(r.change.after.memory) > 2048
	msg := sprintf("%s: memory %s es mas de 2048 MB", [r.address, r.change.after.memory])
}

# Un NAT Gateway por zona
maximo_nat := 2

deny contains msg if {
	nat := lib.de_tipo("aws_nat_gateway")
	count(nat) > maximo_nat
	msg := sprintf("hay %d NAT Gateway y el diseno usa como maximo %d (uno por zona)", [count(nat), maximo_nat])
}