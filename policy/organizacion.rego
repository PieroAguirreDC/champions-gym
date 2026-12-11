# Reglas del equipo: etiquetas, nombres y region
package organizacion

import data.lib
import rego.v1

etiquetas_obligatorias := {"Project", "Environment", "ManagedBy"}

# Toda la infraestructura lleva las etiquetas de default_tags
deny contains msg if {
	some r in lib.cambios
	etiquetas := r.change.after.tags_all
	is_object(etiquetas)
	some e in etiquetas_obligatorias
	not etiquetas[e]
	msg := sprintf("%s: le falta la etiqueta %s", [r.address, e])
}

deny contains msg if {
	some r in lib.cambios
	proyecto := r.change.after.tags_all.Project
	proyecto != "champions-gym"
	msg := sprintf("%s: la etiqueta Project debe ser champions-gym y es %s", [r.address, proyecto])
}

# Los nombres empiezan con champions-gym- para saber de un vistazo que es del proyecto
campo_nombre := {
	"aws_apigatewayv2_api": "name",
	"aws_apigatewayv2_vpc_link": "name",
	"aws_appautoscaling_policy": "name",
	"aws_cloudwatch_metric_alarm": "alarm_name",
	"aws_db_instance": "identifier",
	"aws_db_subnet_group": "name",
	"aws_ecs_cluster": "name",
	"aws_ecs_service": "name",
	"aws_ecs_task_definition": "family",
	"aws_iam_role": "name",
	"aws_lb": "name",
	"aws_lb_target_group": "name",
	"aws_s3_bucket": "bucket",
	"aws_security_group": "name",
	"aws_wafv2_web_acl": "name",
}

deny contains msg if {
	some r in lib.cambios
	campo := campo_nombre[r.type]
	nombre := r.change.after[campo]
	is_string(nombre)
	not startswith(nombre, "champions-gym-")
	msg := sprintf("%s: el nombre %s debe empezar con champions-gym-", [r.address, nombre])
}

# Todo se despliega en sa-east-1
deny contains msg if {
	region := input.variables.aws_region.value
	region != "sa-east-1"
	msg := sprintf("aws_region es %s: el proyecto solo usa sa-east-1", [region])
}