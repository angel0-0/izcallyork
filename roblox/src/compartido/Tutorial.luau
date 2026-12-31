--!strict
-- Tutorial de un minuto: solo la lista y los números. El servidor (servidor/Zonas) mide cada paso y paga;
-- el teléfono (cliente/Zonas) enseña el texto. En el perfil, p.tutorial = pasos cumplidos (0 a 5) o TERMINADO.
export type Paso = { id: string, teclado: string, tactil: string }

local lista: { Paso } = {
	{ id = "camina", teclado = "Camina 15 metros con W, A, S y D", tactil = "Camina 15 metros: arrastra el dedo a la izquierda" },
	{ id = "toma", teclado = "Busca la Paquetería y mantén F para tomar un paquete", tactil = "Busca la Paquetería y mantén el dedo en el botón" },
	{ id = "entrega", teclado = "Lleva el paquete a la luz amarilla y espera ahí", tactil = "Lleva el paquete a la luz amarilla y espera ahí" },
	{ id = "vehiculo", teclado = "Acércate a un vehículo y mantén F para subirte", tactil = "Acércate a un vehículo y mantén el dedo en el botón" },
	{ id = "alto", teclado = "Apunta a una pared y mantén E para engancharte", tactil = "Apunta a una pared y toca Gancho" },
}

return {
	lista = lista,
	-- textos de repuesto
	sinPaquete = "Se perdió el paquete: toma otro en la Paquetería y entrégalo",
	sinGancho = "Súbete a algo de más de 3 metros de alto",
	PREMIO = 150,
	PASEO = 15, -- metros
	ALTO = 3, -- metros
	TERMINADO = 6, -- saltado o cobrado: no vuelve a salir
}
