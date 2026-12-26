--!strict
--[[
	Types
	Propósito: tipos compartidos del sistema de enemigos.
	Alcance (Fase 1): forma del config, contrato mínimo de EnemyController y
	tipo de los elementos que el controller rastrea para limpiar.
	Los tipos de StateMachine, States y subsistemas se definen en su fase.
	Dependencias: ninguna.
	Interfaz pública: solo `export type`.
]]

export type DetectionConfig = {
	WakeRange: number, -- Dormido -> Vigilancia (solo distancia)
	Range: number, -- alcance de detección visual
	LoseRange: number, -- distancia a la que se pierde al objetivo
	VisionAngle: number, -- ángulo total del cono de visión, en grados
	Interval: number, -- segundos entre chequeos de percepción
	AlertDuration: number, -- Vigilancia -> Dormido sin estímulos
	LoseSightTime: number, -- segundos sin línea de visión antes de perder al objetivo
}

export type MovementAgentConfig = {
	Radius: number,
	Height: number,
	CanJump: boolean,
}

export type MovementConfig = {
	WalkSpeed: number,
	ChaseSpeed: number,
	RepathDistance: number,
	RepathInterval: number,
	WaypointSpacing: number,
	WaypointReachedDistance: number,
	Agent: MovementAgentConfig,
}

export type CombatConfig = {
	AttackRange: number,
	Damage: number,
	Cooldown: number,
	ImpactMarker: string, -- nombre del Animation Marker de impacto
	FallbackImpactDelay: number, -- segundos hasta el impacto si no hay marker
	RecoveryTime: number,
	HitRangeTolerance: number, -- multiplicador de AttackRange al validar el impacto
}

export type AIConfig = {
	InitialState: string,
}

export type AnimationsConfig = {
	Idle: string,
	Walk: string,
	Run: string,
	Attack: string,
	Hit: string,
	Death: string,
}

export type EnemyConfig = {
	Name: string,
	Detection: DetectionConfig,
	Movement: MovementConfig,
	Combat: CombatConfig,
	AI: AIConfig,
	Animations: AnimationsConfig,
}

-- Elementos que el controller sabe liberar en destroy().
export type Trackable = RBXScriptConnection | thread

-- Interfaz de un State (Fase 2). Los States son stateless: tablas planas que
-- reciben el controller como argumento. El estado por enemigo vive en el controller.
export type State = {
	transitions: { string }, -- states a los que puede pasar (tabla de §6)
	enter: (controller: EnemyController) -> (),
	update: (dt: number, controller: EnemyController) -> (),
	exit: (controller: EnemyController) -> (),
}

-- Contrato público de la máquina de estados (Fase 2).
export type StateMachine = {
	setState: (self: StateMachine, name: string) -> (),
	update: (self: StateMachine, dt: number) -> (),
	getCurrent: (self: StateMachine) -> string?,
	hasState: (self: StateMachine, name: string) -> boolean,
	destroy: (self: StateMachine) -> (),
	-- Solo debug: falla fuera de Studio. El código de juego no debe llamarlo.
	_debugSetState: (self: StateMachine, name: string) -> (),
}

-- Contrato público del controller.
export type EnemyController = {
	start: (self: EnemyController) -> (),
	destroy: (self: EnemyController) -> (),
	isDestroyed: (self: EnemyController) -> boolean,
	getModel: (self: EnemyController) -> Model,
	getConfig: (self: EnemyController) -> EnemyConfig,
	getState: (self: EnemyController) -> string?,
	getStateMachine: (self: EnemyController) -> StateMachine?,
	getTarget: (self: EnemyController) -> Player?,
	setTarget: (self: EnemyController, player: Player?) -> (),
	getLastKnownPosition: (self: EnemyController) -> Vector3?,
	setLastKnownPosition: (self: EnemyController, position: Vector3?) -> (),
}

return {}