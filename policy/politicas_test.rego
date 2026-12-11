# Pruebas de las politicas
package pruebas

import data.costos
import data.organizacion
import data.rnf
import data.seguridad
import rego.v1

# Un plan de mentira con un solo recurso
plan(tipo, despues) := {
	"variables": {"aws_region": {"value": "sa-east-1"}},
	"resource_changes": [{
		"address": sprintf("%s.prueba", [tipo]),
		"type": tipo,
		"change": {"actions": ["create"], "after": despues},
	}],
}

bd_correcta := {
	"identifier": "champions-gym-prod-db",
	"instance_class": "db.t4g.micro",
	"publicly_accessible": false,
	"storage_encrypted": true,
	"multi_az": true,
	"tags_all": {"Project": "champions-gym", "Environment": "prod", "ManagedBy": "terraform"},
}

test_bd_correcta_pasa if {
	entrada := plan("aws_db_instance", bd_correcta)
	count(costos.deny) == 0 with input as entrada
	count(seguridad.deny) == 0 with input as entrada
	count(organizacion.deny) == 0 with input as entrada
	count(rnf.warn) == 0 with input as entrada
}

test_bd_grande_falla if {
	entrada := plan("aws_db_instance", object.union(bd_correcta, {"instance_class": "db.m5.large"}))
	count(costos.deny) == 1 with input as entrada
}

test_bd_publica_falla if {
	entrada := plan("aws_db_instance", object.union(bd_correcta, {"publicly_accessible": true}))
	count(seguridad.deny) == 1 with input as entrada
}

test_bd_sin_standby_solo_avisa if {
	entrada := plan("aws_db_instance", object.union(bd_correcta, {"multi_az": false}))
	count(rnf.warn) == 1 with input as entrada
	count(rnf.deny) == 0 with input as entrada
}

test_falta_etiqueta_falla if {
	sin_etiquetas := object.remove(bd_correcta, {"tags_all"})
	entrada := plan("aws_db_instance", object.union(sin_etiquetas, {"tags_all": {"Project": "champions-gym"}}))
	count(organizacion.deny) == 2 with input as entrada
}

test_nombre_sin_prefijo_falla if {
	entrada := plan("aws_db_instance", object.union(bd_correcta, {"identifier": "mi-base"}))
	count(organizacion.deny) == 1 with input as entrada
}

test_otra_region_falla if {
	entrada := object.union(plan("aws_db_instance", bd_correcta), {"variables": {"aws_region": {"value": "us-east-1"}}})
	count(organizacion.deny) == 1 with input as entrada
}

# Un plan de mentira con varios NAT Gateway
plan_nat(cantidad) := {
	"variables": {"aws_region": {"value": "sa-east-1"}},
	"resource_changes": [r |
		some i in numbers.range(1, cantidad)
		r := {"address": sprintf("aws_nat_gateway.prueba[%d]", [i]), "type": "aws_nat_gateway", "change": {"actions": ["create"], "after": {}}}
	],
}

test_dos_nat_pasa if {
	count(costos.deny) == 0 with input as plan_nat(2)
}

test_tres_nat_falla if {
	count(costos.deny) == 1 with input as plan_nat(3)
}

test_alb_publico_falla if {
	entrada := plan("aws_lb", {"internal": false})
	count(seguridad.deny) == 1 with input as entrada
}

test_entrada_abierta_falla if {
	entrada := plan("aws_vpc_security_group_ingress_rule", {"cidr_ipv4": "0.0.0.0/0"})
	count(seguridad.deny) == 1 with input as entrada
}

test_logs_7_dias_falla if {
	entrada := plan("aws_cloudwatch_log_group", {"retention_in_days": 7})
	count(rnf.deny) == 1 with input as entrada
}

test_mas_de_10_tareas_falla if {
	entrada := plan("aws_appautoscaling_target", {"min_capacity": 2, "max_capacity": 20})
	count(rnf.deny) == 1 with input as entrada
}

test_mas_de_500_por_segundo_falla if {
	ajustes := {"default_route_settings": [{"throttling_rate_limit": 1000, "throttling_burst_limit": 1000}]}
	entrada := plan("aws_apigatewayv2_stage", ajustes)
	count(rnf.deny) == 1 with input as entrada
}