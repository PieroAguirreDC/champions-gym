# Valores de los RNF del informe que no se pueden cambiar sin avisar al equipo
package rnf

import data.lib
import rego.v1

#RNF6: los logs se guardan 30 dias
deny contains msg if {
	some r in lib.de_tipo("aws_cloudwatch_log_group")
	dias := r.change.after.retention_in_days
	dias != 30
	msg := sprintf("%s: guarda los logs %v dias y el RNF 6 pide 30", [r.address, dias])
}

#RNF11: entre 2 y 10 tareas
deny contains msg if {
	some r in lib.de_tipo("aws_appautoscaling_target")
	r.change.after.min_capacity < 2
	msg := sprintf("%s: min_capacity %v es menos de 2 (RNF 11)", [r.address, r.change.after.min_capacity])
}

deny contains msg if {
	some r in lib.de_tipo("aws_appautoscaling_target")
	r.change.after.max_capacity > 10
	msg := sprintf("%s: max_capacity %v es mas de 10 (RNF 11)", [r.address, r.change.after.max_capacity])
}

#RNF18: API Gateway acepta como maximo 500 peticiones por segundo
deny contains msg if {
	some r in lib.de_tipo("aws_apigatewayv2_stage")
	some ajuste in r.change.after.default_route_settings
	ajuste.throttling_rate_limit > 500
	msg := sprintf("%s: throttling_rate_limit %v es mas de 500 (RNF 18)", [r.address, ajuste.throttling_rate_limit])
}

#RNF13: el diagrama lleva standby. Se permite apagarlo mientras prueban, pero se avisa
warn contains msg if {
	some r in lib.de_tipo("aws_db_instance")
	r.change.after.multi_az != true
	msg := sprintf("%s: multi_az = false; el RNF 13 y el diagrama piden standby", [r.address])
}