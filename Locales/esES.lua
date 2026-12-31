--[[----------------------------------------------------------------------------
    AssistantButtonVisualizer - Spanish strings (esES, also used for esMX)
------------------------------------------------------------------------------]]

local _, ns = ...

ns.Locales = ns.Locales or {}

ns.Locales.esES = {
    -- General
    CLEARED_OLD_SLOT = "se ha quitado el hechizo del Botón Asistente de la casilla |cffffd200%d|r; ya no hace falta.",
    POSITION_RESET = "el botón ha vuelto al centro de la pantalla.",
    PROFILE_COPIED = "se ha copiado el perfil |cffffd200%s|r.",
    PROFILE_RESET_DONE = "se ha restablecido el perfil activo.",
    MOVER_HINT = "Arrastra para mover. Clic derecho o Escape para terminar.",
    HELP_HEADER = "comandos:",
    HELP_OPTIONS = "|cffffd200/abv|r - abre las opciones",
    HELP_MOVE = "|cffffd200/abv move|r - mueve el botón",
    HELP_RESET = "|cffffd200/abv reset|r - devuelve el botón al centro",
    HELP_HELP = "|cffffd200/abv help|r - muestra esta ayuda",

    -- Options
    HEADER_LOOK = "Aspecto",
    OPTION_size = "Tamaño",
    TIP_size = "Lado del icono.",
    OPTION_shape = "Forma",
    TIP_shape = "Forma del icono. El borde y el destello la siguen.",
    SHAPE_square = "Cuadrado",
    SHAPE_rounded = "Redondeado",
    SHAPE_circle = "Círculo",
    SHAPE_soft = "Círculo difuminado",
    OPTION_border = "Borde",
    TIP_border = "El de botón de acción solo existe para la forma cuadrada.",
    BORDER_none = "Ninguno",
    BORDER_thin = "Fino",
    BORDER_blizzard = "Botón de acción",
    OPTION_cropIcon = "Recortar el icono",
    TIP_cropIcon = "Quita el marco oscuro que traen los iconos del juego.",
    OPTION_alphaCombat = "Opacidad en combate",
    TIP_alphaCombat = "Lo que se ve el botón mientras luchas.",
    OPTION_alphaOutOfCombat = "Opacidad en calma",
    TIP_alphaOutOfCombat = "Lo que se ve fuera de combate. Con 0 desaparece.",
    OPTION_fade = "Tiempo de fundido",
    TIP_fade = "Lo que tarda en aparecer, irse o cambiar de opacidad. Con 0 es inmediato.",

    HEADER_SIGNALS = "Señales en el icono",
    OPTION_glow = "Destello al cambiar",
    TIP_glow = "Un brillo corto cuando cambia el hechizo sugerido.",
    OPTION_colorByState = "Color según el uso",
    TIP_colorByState = "Rojo si está lejos, azul si te falta recurso y gris si no se puede usar.",

    HEADER_VISIBILITY = "Cuándo se ve",
    OPTION_visibility = "Mostrar el botón",
    TIP_visibility = "Cuándo puede verse.",
    VISIBILITY_ALWAYS = "Siempre",
    VISIBILITY_COMBAT = "En combate",
    VISIBILITY_HOSTILE = "Con un objetivo hostil",
    VISIBILITY_INSTANCE = "En instancias",
    OPTION_hideMounted = "Ocultar en montura",
    TIP_hideMounted = "Solo fuera de combate.",
    OPTION_hideWithoutSuggestion = "Ocultar sin sugerencia",
    TIP_hideWithoutSuggestion = "Si lo desactivas, se queda un icono gris.",

    HEADER_POSITION = "Posición",
    OPTION_move = "Mover el botón",
    TIP_move = "Cierra las opciones y deja arrastrar el botón. Igual que /abv move, y también se mueve en el Modo Edición. Al jugar no se arrastra y los clics lo atraviesan.",
    BUTTON_move = "Mover",
    OPTION_center = "Centro de la pantalla",
    TIP_center = "Devuelve el botón al centro.",
    BUTTON_center = "Centrar",

    HEADER_PROFILE = "Perfil activo: %s",
    PROFILE_SHARED = "Compartido",
    OPTION_mode = "Usar un perfil",
    TIP_mode = "Al cambiar, el perfil nuevo empieza como copia del que tenías.",
    PROFILE_MODE_account = "Compartido por todos",
    PROFILE_MODE_character = "Por personaje",
    PROFILE_MODE_spec = "Por especialización",
    OPTION_copy = "Copiar de otro",
    TIP_copy = "Sustituye todo lo del perfil activo, también la posición.",
    PICK_PROFILE = "Elige un perfil",
    OPTION_reset = "Volver a empezar",
    TIP_reset = "Deja el perfil activo como de serie, también la posición.",
    BUTTON_reset = "Restablecer",

    HEADER_LANGUAGE = "Idioma",
    OPTION_locale = "Idioma del addon",
    TIP_locale = "Los nombres de esta página cambian al recargar la interfaz.",
    LOCALE_auto = "El del juego",
    LOCALE_enUS = "English",
    LOCALE_esES = "Español",
    RELOAD_TEXT = "Hay que recargar la interfaz para cambiar los nombres de la página de opciones.",
    RELOAD_NOW = "Recargar",
    RELOAD_LATER = "Más tarde",

    NO_EFFECT_SOFT = "Sin efecto: el círculo difuminado no lleva borde.",
    NO_EFFECT_ONLY_COMBAT = "Sin efecto: ahora solo se muestra en combate.",
    NO_EFFECT_CENTERED = "Ya está en el centro.",
    NO_EFFECT_NO_PROFILES = "No hay otro perfil.",

    PERCENT = "%d %%",
    SECONDS = "%.1f s",
}
