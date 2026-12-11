# Funciones comunes para las politicas: que recursos crea o cambia el plan
package lib

import rego.v1

# Recursos que el plan va a crear o cambiar 
cambios contains r if {
	some r in input.resource_changes
	some accion in r.change.actions
	accion in {"create", "update"}
}

# Recursos de un tipo
de_tipo(tipo) := {r | some r in cambios; r.type == tipo}