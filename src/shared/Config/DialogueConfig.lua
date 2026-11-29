
local DialogueConfig = {}

DialogueConfig.Dialogues = {

    Hake_start = {

        startNode = "start",

        nodes = {

            start = {
                speaker = "Hake",

                text = "Hola, viajero. Esta ciudad ya no es un lugar seguro. ¿Qué te trae por aquí?",

                choices = {
                    {
                        text = "Estoy buscando una nueva aventura.",
                        nextNode = "adventure",
                    },

                    {
                        text = "¿Qué le paso a este lugar?",
                        nextNode = "problem",
                    },

                    {
                        text = "No me interesa.",
                        nextNode = "leave",
                    },
                },
            },

            adventure = {
                speaker = "Hake",

                text = "Entonces ¿Crees que puedes ayudarme?. Necesito a alguien valiente que se enfrente a esas extrañas criaturas.",

                choices = {
                    {
                        text = "¿Qué tipo de ayuda necesitas?",
                        nextNode = "quest_offer",
                    },
                },
            },

            problem = {
                speaker = "Hake",

                text = "Últimamente han aparecido unas criaturas extrañas dentro de esta ciudad. Los habitantes tienen miedo de salir.",

                choices = {
                    {
                        text = "Puedo ayudarte con eso.",
                        nextNode = "quest_offer",
                    },

                    {
                        text = "Eso suena muy peligroso. No puedo ayudarte.",
                        nextNode = "leave",
                    },
                },
            },

            leave = {
                speaker = "Hake",

                text = "Comprendo. Si cambias de opinión, me encontrarás por aquí.",

                choices = {},
            },

            quest_offer = {
                speaker = "Hake",

                text = "Necesito que elimines cinco de esas criaturas. ¿Puedes hacerlo?",

                choices = {
                    {
                        text = "Claro, Cuenta conmigo.",
                    },

                    {
                        text = "Ahora no, gracias.",
                        nextNode = "leave",
                    },
                },
            },
        },
    },

    Chulis_start = {

        startNode = "start",

        nodes = {

            start = {
                speaker = "Chulis",

                text = "Hola, mi amor",

                choices = {
                    {
                        text = "Estoy buscando una nueva aventura.",
                        nextNode = "adventure",
                    },

                    {
                        text = "¿Qué le paso a este lugar?",
                        nextNode = "problem",
                    },

                    {
                        text = "No me interesa.",
                        nextNode = "leave",
                    },
                },
            },

            adventure = {
                speaker = "Chulis",

                text = "Entonces ¿Crees que puedes ayudarme?. Necesito a alguien valiente que se enfrente a esas extrañas criaturas.",

                choices = {
                    {
                        text = "¿Qué tipo de ayuda necesitas?",
                        nextNode = "quest_offer",
                    },
                },
            },

            problem = {
                speaker = "Chulis",

                text = "Últimamente han aparecido unas criaturas extrañas dentro de esta ciudad. Los habitantes tienen miedo de salir.",

                choices = {
                    {
                        text = "Puedo ayudarte con eso.",
                        nextNode = "quest_offer",
                    },

                    {
                        text = "Eso suena muy peligroso. No puedo ayudarte.",
                        nextNode = "leave",
                    },
                },
            },

            leave = {
                speaker = "Chulis",

                text = "Comprendo. Si cambias de opinión, me encontrarás por aquí.",

                choices = {},
            },

            quest_offer = {
                speaker = "Chulis",

                text = "Necesito que elimines cinco de esas criaturas. ¿Puedes hacerlo?",

                choices = {
                    {
                        text = "Claro, Cuenta conmigo.",
                    },

                    {
                        text = "Ahora no, gracias.",
                        nextNode = "leave",
                    },
                },
            },
        },
    },
}

return DialogueConfig
