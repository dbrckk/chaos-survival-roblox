local CoreLocalization = {}

local TEXT = {
    en = {
        ENTER_ARENA = "ENTER THE ARENA",
        SPLASH_GOAL = "YOUR GOAL: STAY ALIVE",
        SPLASH_RULE = "SURVIVE UNTIL THE TIMER HITS 0",
        SYNCING_PROGRESS = "SYNCING PROGRESS",
        READY = "READY",
        ENTERING_ARENA = "ENTERING ARENA",
        PREPARING_NEXT_ARENA = "PREPARING THE ARENA",
        PREPARING_NEXT_ARENA_HINT = "VOTING CLOSED • GET READY TO MOVE",
        SURVIVE_ADAPT_ESCAPE = "SURVIVE  •  ADAPT  •  ESCAPE",
        SURVIVE_ZERO = "SURVIVE UNTIL 0",
        SURVIVE = "SURVIVE",
        VOTE_TITLE = "CHOOSE THE NEXT CHAOS",
        YOUR_CHOICE_WON = "YOUR CHOICE WON",
        CHAOS_SELECTED = "CHAOS SELECTED",
        GET_READY = "GET READY",
        SURVIVORS_READY = "%d SURVIVORS READY  •  SURVIVE UNTIL 0",
        SURVIVORS = "%d SURVIVORS  •  SURVIVE UNTIL 0",
        SURVIVORS_JOINING = "SURVIVORS JOINING",
        SURVIVOR_COUNT = "%d SURVIVORS",
        ALIVE_COUNT = "%d / %d ALIVE",
        SHARD_ONE = "SHARD  1",
        SHARDS_COUNT = "SHARDS  %d",
        STAY_ALIVE = "STAY ALIVE",
        STAY_ALERT = "STAY ALERT",
        INTENSE = "INTENSE",
        FASTER = "FASTER",
        IMPACT_WAVE_SWEEP = "MOVING FRONT",
        IMPACT_WAVE_FLANKS = "CROSSFIRE",
        IMPACT_WAVE_SWEEP_SUB = "WATCH THE FRONT MOVE SIDEWAYS",
        IMPACT_WAVE_FLANKS_SUB = "WATCH BOTH FLANKS",
        DOUBLE_COLLAPSE = "DOUBLE DECK DANGER",
        DOUBLE_COLLAPSE_SUB = "TWO DISTANT PLATFORMS CAN DROP TOGETHER",
        LAVA_SURGE_SOON = "LAVA SURGE INCOMING",
        LAVA_SURGE_SOON_SUB = "CLIMB HIGHER • THE LAVA WILL SPEED UP",
        LAVA_SURGE_ACTIVE = "LAVA SURGE",
        LAVA_SURGE_ACTIVE_SUB = "RISE FASTER • REACH HIGH GROUND",
        LAVA_FINAL_RISE = "FINAL LAVA RISE",
        LAVA_FINAL_RISE_SUB = "KEEP YOUR HEIGHT UNTIL THE TIMER ENDS",
        LAVA_HIGH_GROUND = "↑ HIGH GROUND",
        SPEED_TEMPO_SURGE = "SPEED BURST",
        SPEED_TEMPO_SURGE_SUB = "BRAKE BEFORE THE EDGE",
        SPEED_STATUS_FAST = "FAST PACE",
        SPEED_STATUS_CONTROL = "CONTROL PACE",
        SPEED_TEMPO_RECOVER = "CONTROL WINDOW",
        SPEED_TEMPO_RECOVER_SUB = "REPOSITION BEFORE THE NEXT BOOST",
        GRAVITY_PULL_RISING = "GRAVITY GETTING STRONGER",
        GRAVITY_PULL_RISING_SUB = "LAND NOW • JUMPS ARE GETTING SHORTER",
        GRAVITY_FLOAT_RETURNING = "LIGHT GRAVITY RETURNING",
        GRAVITY_FLOAT_RETURNING_SUB = "PREPARE FOR LONGER JUMPS",
        BLACKOUT_POWER_RETURN = "POWER RETURN",
        BLACKOUT_POWER_RETURN_SUB = "SCAN THE ROUTES WHILE LIGHTS ARE UP",
        BLACKOUT_LIGHTS_DIM = "LIGHTS DIMMING",
        BLACKOUT_LIGHTS_DIM_SUB = "REMEMBER YOUR SAFE ROUTE",
        NEXT_CHAOS_IN = "NEXT CHAOS IN %ds",
        NEXT_CHAOS_SOON = "NEXT CHAOS SOON",
        RESULT_LOBBY_IN = "BACK TO LOBBY IN %ds",
        RESULT_LOBBY_SOON = "RETURNING TO LOBBY",
        RESULT_TIME_PLAYED = "SURVIVAL: %d s",
        RESULT_SURVIVAL_TIMELINE = "SURVIVAL: %d / %d s",
        RESULT_REWARDS_PENDING = "REWARDS SYNCING...",
        RESULT_REWARDS_UNAVAILABLE = "REWARDS COULD NOT BE VERIFIED",
        RESULT_REWARDS_UNAVAILABLE_TIP = "Some rewards may have applied • check your balance after this round",
        RESULT_REWARDS_TIP = "Your reward receipt is loading • the next round starts automatically",
        RESULT_SPECTATOR_TITLE = "ROUND COMPLETE",
        RESULT_SPECTATOR_REWARD = "SPECTATING",
        RESULT_SPECTATOR_TIP = "Join the next round automatically",
        TOUCH_CONTROLS = "LEFT STICK = MOVE  •  RIGHT BUTTON = JUMP  •  SURVIVE UNTIL 0",
        JUMP_SHOCK_READY = "GET READY",
        JUMP_SHOCK_NOW = "JUMP!",
        ALERT_METEOR = "METEOR",
        ALERT_BOMB = "BOMB",
        ALERT_SWEEP = "CARGO SWEEP",
        ALERT_SHOCK = "SHOCKWAVE",
        ALERT_FREEZE = "FREEZE",
        ALERT_FREEZE_INCOMING = "FREEZE INCOMING",
        ALERT_FREEZE_ACTIVE = "JUMP LOCKED",
        ALERT_SWEEP_MOVE = "LEAVE THE LANE",
        ALERT_TORNADO = "TORNADO",
        ALERT_TORNADO_EXIT = "EXIT WIND ZONE",
        ALERT_LAVA = "LAVA",
        ALERT_LAVA_CLIMB = "GET HIGHER",
        ALERT_LAVA_URGENT = "CLIMB NOW!",
        ALERT_SECONDS = "%.1f s",
        FIRST_WAIT = "AUTOMATIC START  •  SURVIVE UNTIL 0",
        FIRST_WAIT_TOUCH = "MOVE: LEFT STICK\nJUMP: RIGHT BUTTON • AUTO",
        FIRST_WAIT_KEYBOARD = "WASD: MOVE • SPACE: JUMP\nROUND STARTS AUTOMATICALLY",
        FIRST_WAIT_GAMEPAD = "LEFT STICK: MOVE • A: JUMP\nROUND STARTS AUTOMATICALLY",
        FIRST_VOTE = "1/3  PICK A DISASTER (OPTIONAL)  •  NEXT: SURVIVE",
        FIRST_READY = "SPOT THE FIRST PLATFORM",
        FIRST_READY_GRID = "LOOK FOR A LOW DECK",
        FIRST_READY_TOWERS = "LOOK FOR THE FIRST TOWER DECK",
        FIRST_READY_CROSSROADS = "LOOK FOR AN UPHILL ROUTE",
        FIRST_READY_ORBITAL = "LOOK FOR AN OUTER RAMP",
        FIRST_READY_HARBOR = "LOOK FOR A LOW WOODEN DECK",
        FIRST_READY_MAP_LOADING = "ARENA LANDMARKS LOADING",
        FIRST_READY_WATCH = "WATCH THIS ROUND",
        ROUND_START_GO = "GO!",
        FIRST_ROUND = "3/3  DODGE WARNINGS  •  SURVIVE UNTIL 0",
        FIRST_WATCH = "WATCH THIS ROUND  •  YOU WILL PLAY NEXT",
        FIRST_OUT = "YOU'RE OUT  •  WATCH UNTIL THE NEXT ROUND",
        FIRST_RESULT = "ROUND OVER  •  THE NEXT ROUND STARTS AUTOMATICALLY",
        FIRST_TAP_TO_VOTE = "CHOOSE",
        HELP_TITLE = "HOW TO PLAY",
        HELP_STEP_ONE = "1  VOTE  •  Tap a disaster card. Voting is optional.",
        HELP_STEP_TWO = "2  MOVE  •  Left stick to move, right button to jump.",
        HELP_STEP_TWO_DESKTOP = "2  MOVE  •  WASD to move, Space to jump.",
        HELP_STEP_TWO_GAMEPAD = "2  MOVE  •  Left stick to move, A to jump.",
        HELP_STEP_THREE = "3  SURVIVE  •  Dodge danger until the timer reaches 0.",
        HELP_STEP_FOUR = "THAT'S IT!  •  Rounds start on their own. Bonus pickups are optional.",
        HELP_OK = "GOT IT",
        KEYBOARD_CONTROLS = "WASD = MOVE  •  SPACE = JUMP  •  SURVIVE UNTIL 0",
        GAMEPAD_CONTROLS = "LEFT STICK = MOVE  •  A = JUMP  •  SURVIVE UNTIL 0",
        GO_SUB = "REACT  •  MOVE  •  STAY ALIVE",
        POSITION_YOURSELF = "POSITION YOURSELF",
        ONE_PLAYER_REMAINS = "ONE PLAYER REMAINS",
        JUICE_MASTER_TITLE = "MASTER ROUND",
        JUICE_MASTER_SUB = "Challenge complete • Momentum x%d",
        JUICE_LAST_BREATH_TITLE = "LAST-BREATH SURVIVAL",
        JUICE_LAST_BREATH_SUB = "You escaped with almost no health left",
        JUICE_UNSTOPPABLE = "UNSTOPPABLE x%d",
        JUICE_STREAK_BONUS = "Survival streak bonus +%d coins",
        JUICE_HOT_STREAK = "HOT STREAK x%d",
        JUICE_KEEP_RUN = "KEEP THE RUN ALIVE",
        JUICE_FIRST_TITLE = "SURVIVE THE CHAOS",
        JUICE_FIRST_SUB = "Vote • Move • Climb • Stay alive until the timer hits 0",
        NEAR_MISS_TITLE = "CLOSE CALL!",
        JUMP_SHOCK_DODGED = "PERFECT DODGE!",
        NEAR_MISS_COMBO = "CLOSE CALL  x%d",
        NEAR_MISS_EDGE = "%.1fx EDGE",
        NEAR_MISS_CLEARANCE = "%.1f studs clear",
        NEAR_MISS_HAIRLINE = "By a hair",
        JUMP_SHOCK_GOOD_TIMING = "Jump timed with the wave",
        VOTE_SOLO = "YOUR VOTE DECIDES  •  TAP A CHAOS",
        VOTE_MULTI = "TAP A CHAOS TO VOTE",
        VOTE_SAVED = "VOTE SAVED",
        VOTE_PENDING = "SENDING…",
        VOTE_RETRY = "TRY AGAIN",
        VOTE_TIED_LEAD = "TIED",
        VOTE_STYLE_IMPACT = "IMPACTS",
        VOTE_STYLE_TERRAIN = "TERRAIN",
        VOTE_STYLE_TIMING = "TIMING",
        VOTE_STYLE_VISIBILITY = "VISION",
        VOTE_REGISTERED = "CONFIRMED",
        VOTE_PREPARING_HAZARD = "%s SELECTED  •  ARENA LOADING",
        VOTED = "VOTED",
        YOUR_VOTE = "YOUR VOTE",
        LEADING = "LEADING",
        CHOOSE = "CHOOSE",
        RECAP_NEXT_UP = "WAITING FOR THE NEXT ROUND",
        RECAP_VOTE_SECONDS = "VOTE FOR A HAZARD: %d s",
        RECAP_INTERMISSION_SECONDS = "GET READY: %d s",
        RECAP_LOADING_PROFILE = "LOADING YOUR PROFILE",
        RECAP_VOTE_DISASTER = "VOTE FOR A DISASTER",
        TOP = "TOP",
        TAP = "TAP",
        VOTE_ONE = "%d VOTE",
        VOTE_MANY = "%d VOTES",
        NEXT = "NEXT",
        SPECTATOR_NEXT_INDEX = "NEXT\n%d/%d",
        SPECTATING = "SPECTATING  %s",
        JOINING_NEXT = "JOINING NEXT ROUND  •  %s",
        ELIMINATED_WAITING = "ELIMINATED • WAITING FOR NEXT ROUND",
        JOINING_WAITING = "JOINING NEXT ROUND • WAITING FOR SURVIVORS",
        SPECTATOR_PRACTICE = "PRACTICE",
        SPECTATOR_WATCH = "WATCH",
        SPECTATOR_TRAINING = "STEP ON A BOOST PAD",
        SPECTATOR_PRACTICED = "READY FOR THE NEXT ROUND",
        SPECTATOR_LATE_ACTIONS = "TRAIN OR WATCH",
        SPECTATOR_LATE_WATCH = "WATCH",
        ALIVE_SHORT = "%d ALIVE",
        BOT_SHOWDOWN = "FINAL BOT SHOWDOWN",
        BOT_SHOWDOWN_HINT = "WATCH THE FINAL BOTS • NEXT ROUND SOON",
        BOT_SHOWDOWN_LAST = "LAST BOT STANDING",
        BOT_SHOWDOWN_LAST_HINT = "RESULT IN A MOMENT",
        SURVIVOR_LABEL = "SURVIVOR",
        YOU_SURVIVED = "YOU SURVIVED",
        ELIMINATED_FEED = "%s was eliminated",
        WAYFIND_ARENA = "ARENA",
        WAYFIND_ARENA_SUB = "VOTE • SURVIVE • ADAPT",
        WAYFIND_PRACTICE = "PRACTICE",
        WAYFIND_PRACTICE_SUB = "BOOST PADS",
        WAYFIND_TIME_TRIAL = "TIME TRIAL",
        WAYFIND_TIME_TRIAL_SUB = "4 CHECKPOINTS",
        MOTION_REDUCED = "MOTION • REDUCED",
        MOTION_FULL = "MOTION • FULL",
        SETTINGS = "SETTINGS",
        DISTRICT_SECTOR_SIGN = "SECTOR %s\n%s",
        DISTRICT_SECTOR_1 = "OBSERVATORY",
        DISTRICT_SECTOR_2 = "CARGO DEPOT",
        DISTRICT_SECTOR_3 = "POWER PLANT",
        DISTRICT_SECTOR_4 = "COMMS ARRAY",
        DISTRICT_NEXT_JUMP = "NEXT JUMP",
        DISTRICT_OPEN_CACHE = "OPEN SUPPLY CACHE",
        DISTRICT_CLIMB = "CLIMB %d/%d",
        DISTRICT_FAST_TRAVEL = "FAST TRAVEL D%d",
        DISTRICT_NEXT_SIGNAL = "NEXT SIGNAL D%d",
        DISTRICT_NEXT_SIGNAL_GENERIC = "NEXT SIGNAL",
        DISTRICT_SECURE_SIGNAL = "SECURE LIVE SIGNAL",
        DISTRICT_HIGH_ROUTE = "FIND HIGH ROUTE",
        DISTRICT_SHORT_ROUTE = "FIND SHORT ROUTE",
        DISTRICT_SIGNAL_SOON = "SOON",
        DISTRICT_SIGNAL_NOW = "NOW",
        DISTRICT_SIGNAL_OPENS = "OPENS %s • +%d",
        DISTRICT_SIGNAL_ENDS = "ENDS %s • +%d",
        DISTRICT_SIGNAL_OPENS_SHORT = "OPENS %s",
        DISTRICT_SIGNAL_ENDS_SHORT = "ENDS %s",
        DISTRICT_CACHE_REWARD = "CACHE +%d COINS",
        DISTRICT_PROMPT_CLAIM = "CLAIM +%d COINS",
        DISTRICT_PROMPT_CACHE = "DISTRICT SUPPLY",
        DISTRICT_PROMPT_CACHE_ELITE = "ELITE SUPPLY",
        DISTRICT_PROMPT_SIGNAL_CLAIM = "SECURE +2 COINS",
        DISTRICT_PROMPT_SIGNAL = "OPTIONAL SIGNAL",
        DISTRICT_PROMPT_TRANSIT = "FREE TRANSIT %d",
        DISTRICT_PROMPT_TRAVEL_OUT = "TRAVEL TO DISTRICT",
        DISTRICT_PROMPT_TRAVEL_BACK = "RETURN TO HUB",
        DISTRICT_LANDING_JUMP = "JUMP %d/%d",
        MUSIC_VOLUME = "MUSIC  %d%%",
        EFFECTS_VOLUME = "EFFECTS  %d%%",
        INVITE_FRIENDS = "INVITE FRIENDS",
        BRING_BACKUP = "BRING BACKUP",
        CREW_SIGNAL = "CREW SIGNAL",
        PLAY_TOGETHER = "PLAY TOGETHER",
        LAST_CHAOS = "LAST CHAOS",
        SURVIVED_COUNT = "%d / %d SURVIVED",
        CHAOS_PROFILE = "YOUR CHAOS PROFILE",
        PROFILE_STATS = "LVL %d  •  %d WINS  •  %d COINS",
        NEXT_LEVEL_XP = "NEXT LEVEL  •  %d XP TO GO",
        NEXT_LEVEL_READY_SHORT = "NEXT LEVEL READY",
        COLLECTION_PROGRESS = "COLLECTION  %d / %d",
        COLLECTION_SYNCING = "COLLECTION  •  SYNCING",
        CHAOS_RUN = "YOUR CHAOS RUN",
        CHAOS_RUN_COMPLETE = "YOUR CHAOS RUN • COLLECTION COMPLETE",
        RUN_STATS = "LVL %d  •  %d WINS  •  COLLECTION %d/%d",
        RUN_PARKOUR_RECORD = "BEST ×%d",
        RUN_NEXT_LEVEL = "NEXT • LEVEL %d • %d XP TO GO",
        RUN_LEVEL_READY = "LEVEL %d READY",
        FRIEND_JOINED_CREW = "%s JOINED YOUR CREW",
        SOCIAL_REACTION_GG = "GG",
        SOCIAL_REACTION_AGAIN = "AGAIN!",
        SOCIAL_REACTION_WOW = "NO WAY!",
        INVITE_PROMPT_WIN = "Bring your friends into the next Chaos round!",
        INVITE_PROMPT_LOSS = "Bring backup and take the next Chaos together!",
        SHARE_MOMENT = "SHARE THIS MOMENT",
        SHARE_CAPTURING = "CAPTURING...",
        SHARE_UNAVAILABLE = "SHARING UNAVAILABLE",
        SHARE_REASON_LAST_SURVIVOR = "LAST SURVIVOR",
        SHARE_REASON_MASTER = "MASTER ROUND",
        SHARE_REASON_DOUBLE_CHAOS = "DOUBLE CHAOS CLEARED",
        SHARE_REASON_CLUTCH = "CLUTCH SURVIVAL",
        SHARE_REASON_CREW = "CREW MOMENT",
        SHARE_JOINED = "%s JOINED FROM YOUR SHARED MOMENT",
        PRACTICE_BOOST = "TRY BOOST",
        PRACTICE_BOOST_APPLIED = "BOOST ACTIVATED",
        ESCAPE_PAD = "ESCAPE PAD",
        TOWER_SHUTTER_WARNING = "GATE RISING  •  JUMP / WAIT",
        TOWER_SHUTTER_JUMP = "JUMP OVER  /  WAIT",
        DAILY_REWARD = "DAILY REWARD",
        QUESTS = "QUESTS",
        DAILY_QUESTS = "DAILY QUESTS",
        WEEKLY_CHALLENGES = "WEEKLY CHALLENGES",
        COSMETICS = "COSMETICS",
        LOADOUT = "LOADOUT",
        EQUIPPED = "EQUIPPED",
        EQUIP = "EQUIP",
        SUPPORT = "SUPPORT",
        SUPPORT_GAME = "SUPPORT THE GAME",
        FAIR_PLAY = "COSMETIC ONLY • NO GAMEPLAY ADVANTAGE",
        SUPPORT_PACK = "Support Pack",
        COSMETICS_PERMANENT = "%d COSMETICS • PERMANENT",
        OWNED = "OWNED",
        ACHIEVEMENTS = "ACHIEVEMENTS",
        AWARDS = "AWARDS",
        STYLE = "STYLE",
        WEEKLY_COMPLETE = "WEEKLY COMPLETE",
        QUEST_COMPLETE = "QUEST COMPLETE",
        ACHIEVEMENT_UNLOCKED = "ACHIEVEMENT UNLOCKED",
        REWARD_LINE = "%s   +%d coins   +%d XP",
        COINS_XP = "+%d coins   +%d XP",
        RESULT_EXTRA_STREAK = "STREAK +%d",
        RESULT_EXTRA_SHARDS = "SHARDS +%d",
        RESULT_EXTRA_SUPPLIES = "SUPPLIES +%d",
        RESULT_EXTRA_SIGNALS = "SIGNAL +%d",
        RESULT_EXTRA_CHALLENGE = "CHALLENGE +%d",
        RESULT_EXTRA_FLOW = "FLOW +%d",
        RESULT_EXTRA_PARKOUR = "PARKOUR +%d XP",
        RESULT_EXTRA_FUSION = "FUSION +%d",
        RESULT_RUSH_BONUS = "RUSH BONUS",
        RESULT_CLUTCH_TAG = "CLUTCH SURVIVAL",
        RESULT_CHALLENGE_TAG = "CHALLENGE COMPLETE",
        RESULT_SHARDS_TAG = "SHARDS x%d",
        RESULT_SIGNAL_TAG = "SIGNAL SECURED",
        RESULT_CLOSE_CALLS_TAG = "CLOSE CALLS x%d",
        RESULT_MOMENTUM_TAG = "MOMENTUM x%d",
        RESULT_PARKOUR_TAG = "PARKOUR x%d",
        RESULT_MEDALS_TAG = "MEDALS x%d",
        RESULT_TEAM_SHARED_TAG = "TEAM DASH SHARED x%d",
        RESULT_BLAST_SHIELD_TAG = "SHIELD SAVED %d HP",
        RESULT_BLAST_CORRIDOR_TAG = "LINK SAVED %d HP",
        RESULT_BOT_BACKUP_TAG = "BOT HELP x%d",
        RESULT_STREAK_TAG = "STREAK x%d",
        RESULT_CREW_ROUNDS = "CREW • %d ROUNDS TOGETHER",
        RESULT_SURVIVOR_COUNT = "%d SURVIVORS",
        RESULT_SOLE_SURVIVOR = "LAST SURVIVOR",
        RESULT_NEXT_TRY = "NEXT TRY • %s",
        RESULT_FIRST_CHAOS = "FIRST CHAOS CLEARED • survive again to build your streak",
        RESULT_MASTER = "MASTER ROUND • challenge complete • momentum x%d",
        RESULT_FUSION_SURVIVED = "%s SURVIVED • FUSION BONUS +%d",
        RESULT_FLOW_CHALLENGE = "FLOW COMBO +%d • CHALLENGE COMPLETE",
        RESULT_FLOW = "FLOW COMBO • pad → shard chain completed",
        RESULT_CHALLENGE_MEDALS = "CHALLENGE COMPLETE • %s",
        RESULT_CHALLENGE = "ROUND CHALLENGE COMPLETE • bonus secured",
        RESULT_MEDALS = "MEDALS • %s",
        RESULT_CLUTCH = "CLUTCH • you survived at critical health",
        RESULT_STREAK = "STREAK x%d • survive again for +%d streak coins",
        RESULT_TIP = "TIP: %s",
        RESULT_DEFAULT_TIP = "TIP: keep moving and react early to warning zones",
        RESULT_MASTERY = "MASTERY",
        RESULT_NEXT_GOAL_READY = "NEXT GOAL • LEVEL %d READY",
        RESULT_NEXT_GOAL = "NEXT GOAL • LEVEL %d • %d XP TO GO",
        STATS_LINE = "LVL %d    🪙 %d    🏆 %d    XP %d/%d",
        QUEST_ROW = "  %s  •  %s  •  +%d coins",
        WEEKLY_ROW = "  %s  •  %s  •  +%d coins +%d XP",
        ACHIEVEMENT_ROW = "%s  •  %s  •  +%d coins",
        NO_DAILY_QUEST = "No daily quest",
        NO_WEEKLY_CHALLENGE = "No weekly challenge",
        DAY_STREAK = "DAY %d STREAK",
        SOUND_ON = "SOUND • ON",
        SOUND_OFF = "SOUND • OFF",
        HAPTICS_ON = "HAPTICS • ON",
        HAPTICS_OFF = "HAPTICS • OFF",
        TEMP_SESSION_TITLE = "TEMPORARY SESSION",
        TEMP_SESSION_BODY = "Progress will not save • rejoin later",
        SAVE_CONFLICT_TITLE = "SAVE PAUSED",
        SAVE_CONFLICT_BODY = "Another session owns your save • rejoin safely",
        SAVE_FAILED_TITLE = "SAVE RETRY NEEDED",
        SAVE_FAILED_BODY = "Keep playing • the game will retry automatically",
        SAVE_PAUSED_SHORT = "PROGRESS NOT SAVING",
        MOVE_CENTER = "MOVE CENTER",
        DANGER = "DANGER",
        ROUND_CHALLENGE = "ROUND CHALLENGE",
        DONE = "DONE",
        FINAL_RUSH = "FINAL RUSH",
        FINAL_RUSH_SECONDS = "FINAL RUSH  %ds",
        FINAL_RUSH_SUB = "LAST 5 SECONDS • PADS RECHARGE FASTER",
        OVERDRIVE = "OVERDRIVE",
        OVERDRIVE_SECONDS = "OVERDRIVE  %ds",
        OVERDRIVE_SUB = "BOOST PADS • SHARD SURGE • GOLDEN SHARD",
        CHAOS_FUSION = "CHAOS FUSION",
        CHAOS_FUSION_SUB = "SURVIVE BOTH HAZARDS",
        SURVIVE_SECONDS = "SURVIVE  %ds",
    },
    fr = {
        ENTER_ARENA = "ENTRE DANS L'ARÈNE",
        SPLASH_GOAL = "TON BUT : RESTER EN VIE",
        SPLASH_RULE = "SURVIS JUSQU'À 0 SUR LE CHRONO",
        SYNCING_PROGRESS = "SYNCHRONISATION",
        READY = "PRÊT",
        ENTERING_ARENA = "ENTRÉE DANS L'ARÈNE",
        PREPARING_NEXT_ARENA = "PRÉPARATION DE L’ARÈNE",
        PREPARING_NEXT_ARENA_HINT = "VOTE TERMINÉ • PRÉPARE-TOI À BOUGER",
        SURVIVE_ADAPT_ESCAPE = "SURVIS  •  ADAPTE-TOI  •  ÉCHAPPE-TOI",
        SURVIVE_ZERO = "SURVIS JUSQU'À 0",
        SURVIVE = "SURVIS",
        VOTE_TITLE = "CHOISIS LE PROCHAIN CHAOS",
        YOUR_CHOICE_WON = "TON CHOIX A GAGNÉ",
        CHAOS_SELECTED = "CHAOS SÉLECTIONNÉ",
        GET_READY = "PRÉPARE-TOI",
        SURVIVORS_READY = "%d SURVIVANTS PRÊTS  •  SURVIS JUSQU'À 0",
        SURVIVORS = "%d SURVIVANTS  •  SURVIS JUSQU'À 0",
        SURVIVORS_JOINING = "SURVIVANTS EN APPROCHE",
        SURVIVOR_COUNT = "%d SURVIVANTS",
        ALIVE_COUNT = "%d / %d EN VIE",
        SHARD_ONE = "ÉCLAT  1",
        SHARDS_COUNT = "ÉCLATS  %d",
        STAY_ALIVE = "RESTE EN VIE",
        STAY_ALERT = "RESTE VIGILANT",
        INTENSE = "INTENSE",
        FASTER = "PLUS RAPIDE",
        IMPACT_WAVE_SWEEP = "BALAYAGE",
        IMPACT_WAVE_FLANKS = "TIRS CROISÉS",
        IMPACT_WAVE_SWEEP_SUB = "ESQUIVE LE FRONT EN MOUVEMENT",
        IMPACT_WAVE_FLANKS_SUB = "SURVEILLE LES DEUX FLANCS",
        DOUBLE_COLLAPSE = "DOUBLE EFFONDREMENT",
        DOUBLE_COLLAPSE_SUB = "DEUX PLATEFORMES PEUVENT TOMBER EN MÊME TEMPS",
        LAVA_SURGE_SOON = "ACCÉLÉRATION DE LA LAVE",
        LAVA_SURGE_SOON_SUB = "MONTE • LA LAVE VA ACCÉLÉRER",
        LAVA_SURGE_ACTIVE = "LA LAVE ACCÉLÈRE",
        LAVA_SURGE_ACTIVE_SUB = "GRIMPE VITE • GAGNE DE LA HAUTEUR",
        LAVA_FINAL_RISE = "DERNIÈRE MONTÉE",
        LAVA_FINAL_RISE_SUB = "RESTE EN HAUTEUR JUSQU'À LA FIN",
        LAVA_HIGH_GROUND = "↑ POINT HAUT",
        SPEED_TEMPO_SURGE = "ACCÉLÉRATION",
        SPEED_TEMPO_SURGE_SUB = "FREINE AVANT LE BORD",
        SPEED_STATUS_FAST = "RYTHME RAPIDE",
        SPEED_STATUS_CONTROL = "RYTHME CALME",
        SPEED_TEMPO_RECOVER = "PHASE DE CONTRÔLE",
        SPEED_TEMPO_RECOVER_SUB = "REPOSITIONNE-TOI AVANT LE PROCHAIN BOOST",
        GRAVITY_PULL_RISING = "LA GRAVITÉ AUGMENTE",
        GRAVITY_PULL_RISING_SUB = "ATTERRIS • LES SAUTS SERONT PLUS COURTS",
        GRAVITY_FLOAT_RETURNING = "RETOUR DE LA GRAVITÉ LÉGÈRE",
        GRAVITY_FLOAT_RETURNING_SUB = "PRÉPARE-TOI À SAUTER PLUS LOIN",
        BLACKOUT_POWER_RETURN = "RETOUR DE L'ÉCLAIRAGE",
        BLACKOUT_POWER_RETURN_SUB = "REPÈRE LES CHEMINS AVANT LE NOIR",
        BLACKOUT_LIGHTS_DIM = "LES LUMIÈRES BAISSENT",
        BLACKOUT_LIGHTS_DIM_SUB = "SUIS LE PARCOURS QUE TU AS REPÉRÉ",
        NEXT_CHAOS_IN = "PROCHAIN CHAOS DANS %ds",
        NEXT_CHAOS_SOON = "PROCHAIN CHAOS BIENTÔT",
        RESULT_LOBBY_IN = "RETOUR AU LOBBY DANS %ds",
        RESULT_LOBBY_SOON = "RETOUR AU LOBBY",
        RESULT_TIME_PLAYED = "SURVIE : %d s",
        RESULT_SURVIVAL_TIMELINE = "SURVIE : %d / %d s",
        RESULT_REWARDS_PENDING = "RÉCOMPENSES EN COURS...",
        RESULT_REWARDS_UNAVAILABLE = "GAINS NON VÉRIFIÉS",
        RESULT_REWARDS_UNAVAILABLE_TIP = "Certains gains ont pu être attribués • vérifie ton solde après cette manche",
        RESULT_REWARDS_TIP = "Tes gains se synchronisent • la prochaine manche démarre automatiquement",
        RESULT_SPECTATOR_TITLE = "MANCHE TERMINÉE",
        RESULT_SPECTATOR_REWARD = "MODE SPECTATEUR",
        RESULT_SPECTATOR_TIP = "Tu rejoindras automatiquement la prochaine manche",
        TOUCH_CONTROLS = "JOYSTICK GAUCHE = BOUGER  •  BOUTON DROIT = SAUTER  •  SURVIS JUSQU'À 0",
        JUMP_SHOCK_READY = "PRÉPARE-TOI",
        JUMP_SHOCK_NOW = "SAUTE !",
        ALERT_METEOR = "MÉTÉORE",
        ALERT_BOMB = "BOMBE",
        ALERT_SWEEP = "BALAYAGE",
        ALERT_SHOCK = "ONDE DE CHOC",
        ALERT_FREEZE = "GEL",
        ALERT_FREEZE_INCOMING = "GEL IMMINENT",
        ALERT_FREEZE_ACTIVE = "SAUT BLOQUÉ",
        ALERT_SWEEP_MOVE = "QUITTE LA VOIE",
        ALERT_TORNADO = "TORNADE",
        ALERT_TORNADO_EXIT = "SORS DU VENT",
        ALERT_LAVA = "LAVE",
        ALERT_LAVA_CLIMB = "PRENDS DE LA HAUTEUR",
        ALERT_LAVA_URGENT = "MONTE VITE !",
        ALERT_SECONDS = "%.1f s",
        FIRST_WAIT = "DÉPART AUTOMATIQUE  •  SURVIS JUSQU'À 0",
        FIRST_WAIT_TOUCH = "BOUGE : JOYSTICK\nSAUTE : BOUTON DROIT • AUTO",
        FIRST_WAIT_KEYBOARD = "ZQSD/WASD : BOUGE • ESPACE : SAUTE\nDÉPART AUTOMATIQUE",
        FIRST_WAIT_GAMEPAD = "JOYSTICK : BOUGE • A : SAUTE\nDÉPART AUTOMATIQUE",
        FIRST_VOTE = "1/3  CHOISIS UNE CATASTROPHE (FACULTATIF)",
        FIRST_READY = "REPÈRE LE PREMIER PALIER",
        FIRST_READY_GRID = "REPÈRE UN PALIER BAS",
        FIRST_READY_TOWERS = "REPÈRE LE PREMIER PALIER DES TOURS",
        FIRST_READY_CROSSROADS = "REPÈRE UNE VOIE DE MONTÉE",
        FIRST_READY_ORBITAL = "REPÈRE UNE RAMPE EXTÉRIEURE",
        FIRST_READY_HARBOR = "REPÈRE UN PALIER BAS EN BOIS",
        FIRST_READY_MAP_LOADING = "CHARGEMENT DES REPÈRES DE L’ARÈNE",
        FIRST_READY_WATCH = "TU OBSERVES CETTE MANCHE",
        ROUND_START_GO = "PARTEZ !",
        FIRST_ROUND = "3/3  ÉVITE LES ALERTES  •  SURVIS JUSQU'À 0",
        FIRST_WATCH = "REGARDE CETTE MANCHE  •  TU JOUES À LA SUIVANTE",
        FIRST_OUT = "ÉLIMINÉ  •  REGARDE JUSQU'À LA PROCHAINE MANCHE",
        FIRST_RESULT = "MANCHE FINIE  •  LA SUIVANTE DÉMARRE TOUTE SEULE",
        FIRST_TAP_TO_VOTE = "CHOISIR",
        HELP_TITLE = "COMMENT JOUER",
        HELP_STEP_ONE = "1  VOTE  •  Choisis une catastrophe. Ce n'est pas obligatoire.",
        HELP_STEP_TWO = "2  BOUGE  •  Joystick gauche, bouton de saut à droite.",
        HELP_STEP_TWO_DESKTOP = "2  BOUGE  •  Déplacement avec ZQSD/WASD, espace pour sauter.",
        HELP_STEP_TWO_GAMEPAD = "2  BOUGE  •  Joystick gauche, touche A pour sauter.",
        HELP_STEP_THREE = "3  SURVIS  •  Évite les dangers jusqu'à 0 sur le chrono.",
        HELP_STEP_FOUR = "C'EST TOUT !  •  Manches automatiques. Bonus facultatifs.",
        HELP_OK = "J'AI COMPRIS",
        KEYBOARD_CONTROLS = "WASD = BOUGER  •  ESPACE = SAUTER  •  SURVIS JUSQU'À 0",
        GAMEPAD_CONTROLS = "JOYSTICK GAUCHE = BOUGER  •  A = SAUTER  •  SURVIS JUSQU'À 0",
        GO_SUB = "RÉAGIS  •  BOUGE  •  RESTE EN VIE",
        POSITION_YOURSELF = "PLACE-TOI",
        ONE_PLAYER_REMAINS = "UN JOUEUR RESTE EN VIE",
        JUICE_MASTER_TITLE = "MANCHE MAÎTRISÉE",
        JUICE_MASTER_SUB = "Défi terminé • Élan x%d",
        JUICE_LAST_BREATH_TITLE = "SURVIE EXTRÊME",
        JUICE_LAST_BREATH_SUB = "Tu t'en es sorti avec presque plus de vie",
        JUICE_UNSTOPPABLE = "INARRÊTABLE x%d",
        JUICE_STREAK_BONUS = "Bonus de série +%d pièces",
        JUICE_HOT_STREAK = "SÉRIE CHAUDE x%d",
        JUICE_KEEP_RUN = "CONTINUE TA SÉRIE",
        JUICE_FIRST_TITLE = "SURVIS AU CHAOS",
        JUICE_FIRST_SUB = "Vote • Bouge • Grimpe • Reste en vie jusqu'à 0",
        NEAR_MISS_TITLE = "C'ÉTAIT JUSTE !",
        JUMP_SHOCK_DODGED = "ESQUIVE PARFAITE !",
        NEAR_MISS_COMBO = "DE JUSTESSE  x%d",
        NEAR_MISS_EDGE = "%.1fx LIMITE",
        NEAR_MISS_CLEARANCE = "%.1f studs de marge",
        NEAR_MISS_HAIRLINE = "À un cheveu",
        JUMP_SHOCK_GOOD_TIMING = "Saut au bon moment",
        VOTE_SOLO = "TON VOTE DÉCIDE  •  CHOISIS UN CHAOS",
        VOTE_MULTI = "CHOISIS UN CHAOS POUR VOTER",
        VOTE_SAVED = "VOTE ENREGISTRÉ",
        VOTE_PENDING = "ENVOI…",
        VOTE_RETRY = "RÉESSAYER",
        VOTE_TIED_LEAD = "ÉGALITÉ",
        VOTE_STYLE_IMPACT = "IMPACTS",
        VOTE_STYLE_TERRAIN = "TERRAIN",
        VOTE_STYLE_TIMING = "RYTHME",
        VOTE_STYLE_VISIBILITY = "VISION",
        VOTE_REGISTERED = "CONFIRMÉ",
        VOTE_PREPARING_HAZARD = "%s  •  CHARGEMENT DE L’ARÈNE",
        VOTED = "VOTÉ",
        YOUR_VOTE = "TON VOTE",
        LEADING = "EN TÊTE",
        CHOOSE = "CHOISIS",
        RECAP_NEXT_UP = "EN ATTENTE DE LA PROCHAINE MANCHE",
        RECAP_VOTE_SECONDS = "VOTE POUR UN DANGER : %d s",
        RECAP_INTERMISSION_SECONDS = "PRÉPARE-TOI : %d s",
        RECAP_LOADING_PROFILE = "CHARGEMENT DE TON PROFIL",
        RECAP_VOTE_DISASTER = "VOTE POUR UN DANGER",
        TOP = "1ER",
        TAP = "TOUCHE",
        VOTE_ONE = "%d VOTE",
        VOTE_MANY = "%d VOTES",
        NEXT = "SUIVANT",
        SPECTATOR_NEXT_INDEX = "SUIVANT\n%d/%d",
        SPECTATING = "TU REGARDES  %s",
        JOINING_NEXT = "PROCHAINE MANCHE  •  %s",
        ELIMINATED_WAITING = "ÉLIMINÉ • PROCHAINE MANCHE BIENTÔT",
        JOINING_WAITING = "PROCHAINE MANCHE • EN ATTENTE DES SURVIVANTS",
        SPECTATOR_PRACTICE = "ENTRAÎNEMENT",
        SPECTATOR_WATCH = "REGARDER",
        SPECTATOR_TRAINING = "MARCHE SUR UN PAD DE BOOST",
        SPECTATOR_PRACTICED = "PRÊT POUR LA PROCHAINE MANCHE",
        SPECTATOR_LATE_ACTIONS = "TESTE OU REGARDE",
        SPECTATOR_LATE_WATCH = "REGARDE",
        ALIVE_SHORT = "%d EN VIE",
        BOT_SHOWDOWN = "FINALE DES BOTS",
        BOT_SHOWDOWN_HINT = "REGARDE LES DERNIERS BOTS • PROCHAINE MANCHE BIENTÔT",
        BOT_SHOWDOWN_LAST = "DERNIER BOT DEBOUT",
        BOT_SHOWDOWN_LAST_HINT = "RÉSULTAT DANS UN INSTANT",
        SURVIVOR_LABEL = "SURVIVANT",
        YOU_SURVIVED = "TU AS SURVÉCU",
        ELIMINATED_FEED = "%s a été éliminé",
        WAYFIND_ARENA = "ARÈNE",
        WAYFIND_ARENA_SUB = "VOTE • SURVIS • ADAPTE-TOI",
        WAYFIND_PRACTICE = "ENTRAÎNEMENT",
        WAYFIND_PRACTICE_SUB = "PADS DE BOOST",
        WAYFIND_TIME_TRIAL = "CONTRE-LA-MONTRE",
        WAYFIND_TIME_TRIAL_SUB = "4 CHECKPOINTS",
        MOTION_REDUCED = "MOUVEMENT • RÉDUIT",
        MOTION_FULL = "MOUVEMENT • COMPLET",
        SETTINGS = "RÉGLAGES",
        DISTRICT_SECTOR_SIGN = "SECTEUR %s\n%s",
        DISTRICT_SECTOR_1 = "OBSERVATOIRE",
        DISTRICT_SECTOR_2 = "DÉPÔT DE FRET",
        DISTRICT_SECTOR_3 = "CENTRALE",
        DISTRICT_SECTOR_4 = "ANTENNES",
        DISTRICT_NEXT_JUMP = "PROCHAIN SAUT",
        DISTRICT_OPEN_CACHE = "OUVRE LA CAISSE",
        DISTRICT_CLIMB = "MONTE %d/%d",
        DISTRICT_FAST_TRAVEL = "TRANSPORT RAPIDE D%d",
        DISTRICT_NEXT_SIGNAL = "SIGNAL À VENIR D%d",
        DISTRICT_NEXT_SIGNAL_GENERIC = "SIGNAL À VENIR",
        DISTRICT_SECURE_SIGNAL = "ACTIVE LE SIGNAL",
        DISTRICT_HIGH_ROUTE = "TROUVE LE PASSAGE HAUT",
        DISTRICT_SHORT_ROUTE = "TROUVE LE RACCOURCI",
        DISTRICT_SIGNAL_SOON = "BIENTÔT",
        DISTRICT_SIGNAL_NOW = "MAINTENANT",
        DISTRICT_SIGNAL_OPENS = "OUVRE DANS %s • +%d",
        DISTRICT_SIGNAL_ENDS = "FIN DANS %s • +%d",
        DISTRICT_SIGNAL_OPENS_SHORT = "OUVRE %s",
        DISTRICT_SIGNAL_ENDS_SHORT = "FIN %s",
        DISTRICT_CACHE_REWARD = "CAISSE +%d PIÈCES",
        DISTRICT_PROMPT_CLAIM = "RÉCUPÉRER +%d PIÈCES",
        DISTRICT_PROMPT_CACHE = "RAVITAILLEMENT",
        DISTRICT_PROMPT_CACHE_ELITE = "RAVITAILLEMENT ÉLITE",
        DISTRICT_PROMPT_SIGNAL_CLAIM = "ACTIVER +2 PIÈCES",
        DISTRICT_PROMPT_SIGNAL = "SIGNAL OPTIONNEL",
        DISTRICT_PROMPT_TRANSIT = "TRANSPORT GRATUIT %d",
        DISTRICT_PROMPT_TRAVEL_OUT = "VERS LE DISTRICT",
        DISTRICT_PROMPT_TRAVEL_BACK = "RETOUR AU HUB",
        DISTRICT_LANDING_JUMP = "SAUT %d/%d",
        MUSIC_VOLUME = "MUSIQUE  %d%%",
        EFFECTS_VOLUME = "EFFETS  %d%%",
        INVITE_FRIENDS = "INVITER DES AMIS",
        BRING_BACKUP = "APPELLE DU RENFORT",
        CREW_SIGNAL = "SIGNAL D'ÉQUIPE",
        PLAY_TOGETHER = "JOUEZ ENSEMBLE",
        LAST_CHAOS = "DERNIER CHAOS",
        SURVIVED_COUNT = "%d / %d ONT SURVÉCU",
        CHAOS_PROFILE = "TON PROFIL CHAOS",
        PROFILE_STATS = "NIV %d  •  %d VICTOIRES  •  %d PIÈCES",
        NEXT_LEVEL_XP = "NIVEAU SUIVANT  •  %d XP RESTANTS",
        NEXT_LEVEL_READY_SHORT = "NIVEAU SUIVANT PRÊT",
        COLLECTION_PROGRESS = "COLLECTION  %d / %d",
        COLLECTION_SYNCING = "COLLECTION  •  SYNCHRONISATION",
        CHAOS_RUN = "TA COURSE CHAOS",
        CHAOS_RUN_COMPLETE = "TA COURSE CHAOS • COLLECTION TERMINÉE",
        RUN_STATS = "NIV %d  •  %d VICTOIRES  •  COLLECTION %d/%d",
        RUN_PARKOUR_RECORD = "RECORD ×%d",
        RUN_NEXT_LEVEL = "SUIVANT • NIVEAU %d • %d XP RESTANTS",
        RUN_LEVEL_READY = "NIVEAU %d PRÊT",
        FRIEND_JOINED_CREW = "%s A REJOINT TON ÉQUIPE",
        SOCIAL_REACTION_GG = "GG",
        SOCIAL_REACTION_AGAIN = "ENCORE !",
        SOCIAL_REACTION_WOW = "INCROYABLE !",
        INVITE_PROMPT_WIN = "Invite tes amis pour le prochain Chaos !",
        INVITE_PROMPT_LOSS = "Appelle du renfort et affrontez le prochain Chaos ensemble !",
        SHARE_MOMENT = "PARTAGER CE MOMENT",
        SHARE_CAPTURING = "CAPTURE...",
        SHARE_UNAVAILABLE = "PARTAGE INDISPONIBLE",
        SHARE_REASON_LAST_SURVIVOR = "DERNIER SURVIVANT",
        SHARE_REASON_MASTER = "MANCHE MAÎTRISÉE",
        SHARE_REASON_DOUBLE_CHAOS = "DOUBLE CHAOS RÉUSSI",
        SHARE_REASON_CLUTCH = "SURVIE EXTRÊME",
        SHARE_REASON_CREW = "MOMENT D'ÉQUIPE",
        SHARE_JOINED = "%s A REJOINT TON MOMENT PARTAGÉ",
        PRACTICE_BOOST = "ESSAIE LE BOOST",
        PRACTICE_BOOST_APPLIED = "BOOST ACTIVÉ",
        ESCAPE_PAD = "PAD D'ÉVASION",
        TOWER_SHUTTER_WARNING = "PORTILLON  •  SAUTE / ATTENDS",
        TOWER_SHUTTER_JUMP = "SAUTE OU ATTENDS",
        DAILY_REWARD = "RÉCOMPENSE QUOTIDIENNE",
        QUESTS = "QUÊTES",
        DAILY_QUESTS = "QUÊTES QUOTIDIENNES",
        WEEKLY_CHALLENGES = "DÉFIS HEBDOMADAIRES",
        COSMETICS = "COSMÉTIQUES",
        LOADOUT = "ÉQUIPEMENT",
        EQUIPPED = "ÉQUIPÉ",
        EQUIP = "ÉQUIPER",
        SUPPORT = "SOUTENIR",
        SUPPORT_GAME = "SOUTENIR LE JEU",
        FAIR_PLAY = "COSMÉTIQUE UNIQUEMENT • AUCUN AVANTAGE DE JEU",
        SUPPORT_PACK = "Pack soutien",
        COSMETICS_PERMANENT = "%d COSMÉTIQUES • PERMANENTS",
        OWNED = "POSSÉDÉ",
        ACHIEVEMENTS = "SUCCÈS",
        AWARDS = "SUCCÈS",
        STYLE = "STYLE",
        WEEKLY_COMPLETE = "DÉFI HEBDOMADAIRE TERMINÉ",
        QUEST_COMPLETE = "QUÊTE TERMINÉE",
        ACHIEVEMENT_UNLOCKED = "SUCCÈS DÉBLOQUÉ",
        REWARD_LINE = "%s   +%d pièces   +%d XP",
        COINS_XP = "+%d pièces   +%d XP",
        RESULT_EXTRA_STREAK = "SÉRIE +%d",
        RESULT_EXTRA_SHARDS = "ÉCLATS +%d",
        RESULT_EXTRA_SUPPLIES = "RAVITAILLEMENT +%d",
        RESULT_EXTRA_SIGNALS = "SIGNAL +%d",
        RESULT_EXTRA_CHALLENGE = "DÉFI +%d",
        RESULT_EXTRA_FLOW = "FLUIDITÉ +%d",
        RESULT_EXTRA_PARKOUR = "PARCOURS +%d XP",
        RESULT_EXTRA_FUSION = "FUSION +%d",
        RESULT_RUSH_BONUS = "BONUS RUSH",
        RESULT_CLUTCH_TAG = "SURVIE EXTRÊME",
        RESULT_CHALLENGE_TAG = "DÉFI TERMINÉ",
        RESULT_SHARDS_TAG = "ÉCLATS x%d",
        RESULT_SIGNAL_TAG = "SIGNAL SÉCURISÉ",
        RESULT_CLOSE_CALLS_TAG = "RISQUES x%d",
        RESULT_MOMENTUM_TAG = "ÉLAN x%d",
        RESULT_PARKOUR_TAG = "PARCOURS x%d",
        RESULT_MEDALS_TAG = "MÉDAILLES x%d",
        RESULT_TEAM_SHARED_TAG = "DASH PARTAGÉ x%d",
        RESULT_BLAST_SHIELD_TAG = "BOUCLIER : %d PV PRÉSERVÉS",
        RESULT_BLAST_CORRIDOR_TAG = "LIAISON : %d PV PRÉSERVÉS",
        RESULT_BOT_BACKUP_TAG = "AIDE DU BOT x%d",
        RESULT_STREAK_TAG = "SÉRIE x%d",
        RESULT_CREW_ROUNDS = "ÉQUIPE • %d MANCHES ENSEMBLE",
        RESULT_SURVIVOR_COUNT = "%d SURVIVANTS",
        RESULT_SOLE_SURVIVOR = "DERNIER SURVIVANT",
        RESULT_NEXT_TRY = "PROCHAIN ESSAI • %s",
        RESULT_FIRST_CHAOS = "PREMIER CHAOS RÉUSSI • survis encore pour construire ta série",
        RESULT_MASTER = "MANCHE MAÎTRISÉE • défi terminé • élan x%d",
        RESULT_FUSION_SURVIVED = "FUSION %s RÉUSSIE • BONUS +%d",
        RESULT_FLOW_CHALLENGE = "COMBO FLUIDITÉ +%d • DÉFI TERMINÉ",
        RESULT_FLOW = "COMBO FLUIDITÉ • chaîne pad → éclat réussie",
        RESULT_CHALLENGE_MEDALS = "DÉFI TERMINÉ • %s",
        RESULT_CHALLENGE = "DÉFI DE MANCHE TERMINÉ • bonus obtenu",
        RESULT_MEDALS = "MÉDAILLES • %s",
        RESULT_CLUTCH = "SURVIE EXTRÊME • tu as survécu avec très peu de vie",
        RESULT_STREAK = "SÉRIE x%d • survis encore pour +%d pièces de série",
        RESULT_TIP = "CONSEIL : %s",
        RESULT_DEFAULT_TIP = "CONSEIL : continue de bouger et réagis tôt aux zones d'alerte",
        RESULT_MASTERY = "MAÎTRISE",
        RESULT_NEXT_GOAL_READY = "PROCHAIN OBJECTIF • NIVEAU %d PRÊT",
        RESULT_NEXT_GOAL = "PROCHAIN OBJECTIF • NIVEAU %d • %d XP RESTANTS",
        STATS_LINE = "NIV %d    🪙 %d    🏆 %d    XP %d/%d",
        QUEST_ROW = "  %s  •  %s  •  +%d pièces",
        WEEKLY_ROW = "  %s  •  %s  •  +%d pièces +%d XP",
        ACHIEVEMENT_ROW = "%s  •  %s  •  +%d pièces",
        NO_DAILY_QUEST = "Aucune quête quotidienne",
        NO_WEEKLY_CHALLENGE = "Aucun défi hebdomadaire",
        DAY_STREAK = "SÉRIE DE %d JOURS",
        SOUND_ON = "SON • ACTIVÉ",
        SOUND_OFF = "SON • COUPÉ",
        HAPTICS_ON = "VIBRATIONS • ACTIVÉES",
        HAPTICS_OFF = "VIBRATIONS • COUPÉES",
        TEMP_SESSION_TITLE = "SESSION TEMPORAIRE",
        TEMP_SESSION_BODY = "La progression ne sera pas sauvegardée • reconnecte-toi plus tard",
        SAVE_CONFLICT_TITLE = "SAUVEGARDE EN PAUSE",
        SAVE_CONFLICT_BODY = "Une autre session utilise ta sauvegarde • reconnecte-toi proprement",
        SAVE_FAILED_TITLE = "NOUVEL ESSAI DE SAUVEGARDE",
        SAVE_FAILED_BODY = "Continue de jouer • le jeu réessaiera automatiquement",
        SAVE_PAUSED_SHORT = "PROGRESSION NON SAUVEGARDÉE",
        MOVE_CENTER = "REJOINS LE CENTRE",
        DANGER = "DANGER",
        ROUND_CHALLENGE = "DÉFI DE MANCHE",
        DONE = "RÉUSSI",
        FINAL_RUSH = "SPRINT FINAL",
        FINAL_RUSH_SECONDS = "SPRINT FINAL  %ds",
        FINAL_RUSH_SUB = "5 DERNIÈRES SECONDES • PADS PLUS RAPIDES",
        OVERDRIVE = "SURCHARGE",
        OVERDRIVE_SECONDS = "SURCHARGE  %ds",
        OVERDRIVE_SUB = "PADS BOOSTÉS • PLUS D'ÉCLATS • ÉCLAT DORÉ",
        CHAOS_FUSION = "FUSION CHAOS",
        CHAOS_FUSION_SUB = "SURVIS AUX DEUX DANGERS",
        SURVIVE_SECONDS = "SURVIS  %ds",
    },
}

local HAZARDS = {
    en = {
        Meteors = {name = "METEOR SHOWER", action = "DODGE", hint = "AVOID THE ORANGE WARNING CIRCLES"},
        Bombs = {name = "BOMB RAIN", action = "MOVE OUT", hint = "LEAVE RED MARKERS BEFORE THEY EXPLODE"},
        RisingLava = {name = "RISING LAVA", action = "CLIMB", hint = "CLIMB EARLY AND STAY ABOVE THE LAVA"},
        LowGravity = {name = "MOON GRAVITY", action = "SHORT JUMPS", hint = "USE SHORT JUMPS AND STAY OVER THE ARENA"},
        DisappearingPlatforms = {name = "VANISHING PLATFORMS", action = "KEEP MOVING", hint = "LEAVE FLASHING PLATFORMS NOW"},
        Tornado = {name = "TORNADO", action = "KEEP DISTANCE", hint = "KEEP YOUR DISTANCE FROM THE TORNADO"},
        Freeze = {name = "FREEZE", action = "STAY ON THE DECK", hint = "LAND BEFORE THE PULSE LOCKS YOUR JUMP"},
        SpeedSurge = {name = "SPEED SURGE", action = "CONTROL", hint = "CONTROL YOUR SPEED NEAR THE EDGES"},
        Darkness = {name = "BLACKOUT", action = "CHECK THE EDGES", hint = "CHECK THE EDGES BEFORE YOU JUMP"},
        ShrinkingArena = {name = "SHRINKING ARENA", action = "CENTER", hint = "MOVE TOWARD THE CENTER AS THE ARENA SHRINKS"},
        JumpShock = {name = "SHOCKWAVE", action = "TIME YOUR JUMP", hint = "JUMP JUST BEFORE THE BLUE SHOCKWAVE HITS"},
    },
    fr = {
        Meteors = {name = "PLUIE DE MÉTÉORES", action = "ESQUIVE", hint = "ÉVITE LES CERCLES D'ALERTE ORANGE"},
        Bombs = {name = "PLUIE DE BOMBES", action = "ÉCARTE-TOI", hint = "QUITTE LES ZONES ROUGES AVANT L'EXPLOSION"},
        RisingLava = {name = "LAVE MONTANTE", action = "MONTE", hint = "MONTE VITE ET RESTE AU-DESSUS DE LA LAVE"},
        LowGravity = {name = "GRAVITÉ LUNAIRE", action = "PETITS SAUTS", hint = "FAIS DE PETITS SAUTS ET RESTE AU-DESSUS DE L'ARÈNE"},
        DisappearingPlatforms = {name = "PLATEFORMES INSTABLES", action = "BOUGE", hint = "QUITTE LES PLATEFORMES QUI CLIGNOTENT"},
        Tornado = {name = "TORNADE", action = "GARDE TES DISTANCES", hint = "GARDE TES DISTANCES AVEC LA TORNADE"},
        Freeze = {name = "GEL", action = "RESTE SUR LE PALIER", hint = "ATTERRIS AVANT QUE LE GEL BLOQUE TON SAUT"},
        SpeedSurge = {name = "ACCÉLÉRATION", action = "CONTRÔLE", hint = "CONTRÔLE TA VITESSE PRÈS DES BORDS"},
        Darkness = {name = "BLACKOUT", action = "REPÈRE LES BORDS", hint = "REPÈRE LES BORDS AVANT DE SAUTER"},
        ShrinkingArena = {name = "ARÈNE QUI RÉTRÉCIT", action = "CENTRE", hint = "REJOINS LE CENTRE PENDANT QUE L'ARÈNE RÉTRÉCIT"},
        JumpShock = {name = "ONDE DE CHOC", action = "SAUTE AU BON MOMENT", hint = "SAUTE JUSTE AVANT QUE L'ONDE BLEUE FRAPPE"},
    },
}

-- Vote-only copy previews how each choice plays. Keep the compact line
-- actionable in a narrow card rather than repeating the hazard's name.
local VOTE_TACTICS = {
    Meteors = {
        en = {"Exit the outlines", "Leave diamond-marked circles before impact"},
        fr = {"Sors des contours", "Quitte les cercles à losanges avant l’impact"},
    },
    Bombs = {
        en = {"Clear the blast zone", "Move out as soon as the fuse starts"},
        fr = {"Sors du périmètre", "Écarte-toi dès que la mèche s’allume"},
    },
    RisingLava = {
        en = {"Climb early", "Keep going up while the floor floods"},
        fr = {"Monte dès le départ", "Grimpe sans attendre que le sol soit noyé"},
    },
    LowGravity = {
        en = {"Use short jumps", "Stay over the deck as you drift"},
        fr = {"Fais de petits sauts", "Reste au-dessus du palier en planant"},
    },
    DisappearingPlatforms = {
        en = {"Leave flashing decks", "Switch decks when the warning starts"},
        fr = {"Quitte la dalle en alerte", "Change de palier dès qu’il clignote"},
    },
    Tornado = {
        en = {"Avoid the wind zone", "Keep out of the wind that pulls you in"},
        fr = {"Sors de la zone de vent", "Éloigne-toi de la zone qui t’attire"},
    },
    Freeze = {
        en = {"Land before the pulse", "Land before the freeze locks your jump"},
        fr = {"Atterris avant le gel", "Pose-toi avant que le gel bloque ton saut"},
    },
    SpeedSurge = {
        en = {"Brake at the edges", "Slow down before reaching a ledge"},
        fr = {"Freine aux bords", "Ralentis avant d’arriver au bord"},
    },
    Darkness = {
        en = {"Spot the deck edges", "Locate the edges before you take off"},
        fr = {"Repère les bords", "Vérifie les bords avant de sauter"},
    },
    ShrinkingArena = {
        en = {"Move toward center", "Move inward before the arena closes in"},
        fr = {"Reviens au centre", "Rentre avant que les limites se referment"},
    },
    JumpShock = {
        en = {"Wait for JUMP!", "Jump when the prompt switches to JUMP!"},
        fr = {"Attends « SAUTE ! »", "Saute au signal, pas au début de l’alerte"},
    },
}

local VOTE_STYLE_KEYS = {
    impact = "VOTE_STYLE_IMPACT", terrain = "VOTE_STYLE_TERRAIN",
    timing = "VOTE_STYLE_TIMING", visibility = "VOTE_STYLE_VISIBILITY",
}

local ARENA_COPY = {
    en = {
        Classic = {
            name = "CLASSIC GRID",
            strategy = "Four rising escape routes • jump between low, mid and high decks",
            mechanicName = "ESCAPE PADS",
            mechanicHint = "Blue pads aid escape; touch all four glowing Grid Circuit nodes clockwise for mastery",
        },
        Towers = {
            name = "TOWER RUN",
            strategy = "Four ascending routes • reach the bridges from the central hub",
            mechanicName = "UPDRAFT PADS",
            mechanicHint = "Use cyan pads to climb; three different Skyrails earn one extra bridge surge",
        },
        Crossroads = {
            name = "CROSSROADS",
            strategy = "Four connected switchbacks • climb a side lane to reach the upper interchange",
            mechanicName = "LANE BOOSTERS",
            mechanicHint = "Pink pads launch outward; timed cyan Flux Relays return you to the hub",
        },
        Orbital = {
            name = "ORBITAL RING",
            strategy = "Climb the outer ramps • cross the Helix ring • reach the raised reactor",
            mechanicName = "ORBIT BOOSTERS",
            mechanicHint = "Green pads lead to the Helix; chain three ramp crossings for an optional master pulse",
        },
        Harbor = {
            name = "STORM HARBOR",
            strategy = "Climb the cargo piers • jump between switchbacks • survive to zero",
            mechanicName = "SQUALL TRANSFER PADS",
            mechanicHint = "Cross two blue pads within 14s for a bonus transfer; dodge amber cargo sweeps",
        },
    },
    fr = {
        Classic = {
            name = "GRILLE CLASSIQUE",
            strategy = "Quatre parcours ascendants • saute entre les plateformes basses et hautes",
            mechanicName = "PADS D'ÉVASION",
            mechanicHint = "Les pads bleus aident à fuir ; touche les quatre bornes lumineuses dans le sens horaire",
        },
        Towers = {
            name = "TOURS",
            strategy = "Quatre voies montantes • rejoins les ponts depuis le centre",
            mechanicName = "PADS ASCENDANTS",
            mechanicHint = "Monte avec les pads cyan ; 3 ponts Skyrail différents donnent un élan bonus",
        },
        Crossroads = {
            name = "CARREFOUR",
            strategy = "Quatre voies montantes reliées • prends une branche pour atteindre les hauteurs",
            mechanicName = "BOOSTERS DE VOIE",
            mechanicHint = "Les pads roses propulsent dehors ; les relais cyan te ramènent au centre",
        },
        Orbital = {
            name = "ANNEAU ORBITAL",
            strategy = "Monte par les rampes extérieures • traverse les hélices • rejoins le réacteur",
            mechanicName = "BOOSTERS ORBITAUX",
            mechanicHint = "Les pads verts mènent aux hélices ; enchaîne 3 rampes pour une pulsation bonus"
        },
        Harbor = {
            name = "PORT DES TEMPÊTES",
            strategy = "Monte sur les quais • saute entre les plateformes • survis jusqu'à zéro",
            mechanicName = "PADS DE TRANSFERT",
            mechanicHint = "2 pads bleus différents en 14 s donnent un transfert bonus ; évite le balayage",
        },
    },
}

local ARENA_ALIASES = {
    ["Classic"] = "Classic",
    ["CLASSIC GRID"] = "Classic",
    ["Towers"] = "Towers",
    ["TOWER RUN"] = "Towers",
    ["Crossroads"] = "Crossroads",
    ["CROSSROADS"] = "Crossroads",
    ["Orbital"] = "Orbital",
    ["ORBITAL RING"] = "Orbital",
    ["Harbor"] = "Harbor",
    ["STORM HARBOR"] = "Harbor",
    ["PORT DES TEMPÊTES"] = "Harbor",
}

-- Only an ACTUALLY STARTED server arena mode may replace the
-- ordinary status pill. Each map/mode pair has a bounded, short action
-- in FR/EN; a stale or impossible mode fails closed to the hazard status.
local ARENA_ACTIONS = {
    en = {
        Classic = {
            ClassicSafe = "BLUE PADS: CLIMB",
            ClassicActive = "AMBER LINE: DODGE",
        },
        Towers = {
            TowersSafe = "CYAN PADS: CLIMB",
            TowersActive = "BRIDGE: DETOUR",
            TowersShutters = "GATE: JUMP / WAIT",
        },
        Crossroads = {
            CrossroadsSafe = "PINK PADS: CLIMB",
            CrossroadsActive = "GOLD: SIDE PATH",
        },
        Orbital = {
            OrbitalSafe = "GREEN: CLIMB RAMP",
            OrbitalActive = "HELIX: TRANSFER",
        },
        Harbor = {
            HarborSafe = "BLUE: CROSS DOCKS",
            HarborActive = "SWEEP: JUMP / MOVE",
        },
    },
    fr = {
        Classic = {
            ClassicSafe = "PADS BLEUS : MONTE",
            ClassicActive = "BANDE : ÉVITE",
        },
        Towers = {
            TowersSafe = "PADS CYAN : MONTE",
            TowersActive = "PONT : DÉTOUR",
            TowersShutters = "PORTE : SAUTE/ATTENDS",
        },
        Crossroads = {
            CrossroadsSafe = "PADS ROSES : MONTE",
            CrossroadsActive = "OR : VOIE DE CÔTÉ",
        },
        Orbital = {
            OrbitalSafe = "VERT : MONTE RAMPE",
            OrbitalActive = "HÉLICE : TRANSFERT",
        },
        Harbor = {
            HarborSafe = "BLEU : CHANGE DE QUAI",
            HarborActive = "BALAYAGE : ÉVITE",
        },
    },
}

local function arenaRecord(localeId, arenaIdOrName)
    local language = CoreLocalization.language(localeId)
    local raw = tostring(arenaIdOrName or "")
    local id = ARENA_ALIASES[raw] or raw
    local record = ARENA_COPY[language] and ARENA_COPY[language][id]
    return record or ARENA_COPY.en[id]
end

local QUEST_TITLES = {
    en = {
        PLAY_3 = "Play 3 rounds",
        SURVIVE_2 = "Survive 2 rounds",
        DOUBLE_CHAOS = "Survive a Double Chaos",
        EARN_75 = "Earn 75 round coins",
        PLAY_5 = "Play 5 rounds",
        SURVIVE_3 = "Survive 3 rounds",
        COLLECT_6 = "Collect 6 Chaos Shards",
        PARKOUR_2 = "Chain 3 real jumps in 2 rounds",
        PLAY_20 = "Play 20 rounds",
        SURVIVE_10 = "Survive 10 rounds",
        COLLECT_30 = "Collect 30 Chaos Shards",
        DOUBLE_3 = "Survive 3 Double Chaos rounds",
        EARN_500 = "Earn 500 round coins",
        PARKOUR_8 = "Chain 3 real jumps in 8 rounds",
    },
    fr = {
        PLAY_3 = "Joue 3 manches",
        SURVIVE_2 = "Survis à 2 manches",
        DOUBLE_CHAOS = "Survis à un Double Chaos",
        EARN_75 = "Gagne 75 pièces en manche",
        PLAY_5 = "Joue 5 manches",
        SURVIVE_3 = "Survis à 3 manches",
        COLLECT_6 = "Ramasse 6 éclats du Chaos",
        PARKOUR_2 = "Enchaîne 3 sauts dans 2 manches",
        PLAY_20 = "Joue 20 manches",
        SURVIVE_10 = "Survis à 10 manches",
        COLLECT_30 = "Ramasse 30 éclats du Chaos",
        DOUBLE_3 = "Survis à 3 manches Double Chaos",
        EARN_500 = "Gagne 500 pièces en manche",
        PARKOUR_8 = "Enchaîne 3 sauts dans 8 manches",
    },
}

local ACHIEVEMENT_COPY = {
    en = {
        FIRST_SURVIVOR = {"First Survivor", "Survive your first round"},
        VETERAN_10 = {"Getting Serious", "Play 10 rounds"},
        SURVIVOR_10 = {"Hard To Kill", "Survive 10 rounds"},
        CHAOS_TAMER = {"Chaos Tamer", "Survive 3 Double Chaos rounds"},
        LEVEL_5 = {"Rising Star", "Reach level 5"},
        STREAK_7 = {"Seven Days Strong", "Reach a 7-day login streak"},
    },
    fr = {
        FIRST_SURVIVOR = {"Premier survivant", "Survis à ta première manche"},
        VETERAN_10 = {"Ça devient sérieux", "Joue 10 manches"},
        SURVIVOR_10 = {"Dur à éliminer", "Survis à 10 manches"},
        CHAOS_TAMER = {"Maître du Chaos", "Survis à 3 manches Double Chaos"},
        LEVEL_5 = {"Étoile montante", "Atteins le niveau 5"},
        STREAK_7 = {"Sept jours d'affilée", "Atteins une série de connexion de 7 jours"},
    },
}

local MEDAL_COPY = {
    en = {
        ["FIRST CHAOS"] = "FIRST CHAOS",
        ["SHARD HUNTER"] = "SHARD HUNTER",
        ["MOBILITY ACE"] = "MOBILITY ACE",
        ["DAREDEVIL"] = "DAREDEVIL",
        ["OVERDRIVE RIDER"] = "OVERDRIVE RIDER",
        ["MOMENTUM MASTER"] = "MOMENTUM MASTER",
        ["PARKOUR ACE"] = "PARKOUR ACE",
        ["RIDGE LEGEND"] = "RIDGE LEGEND",
        ["CLUTCH"] = "CLUTCH",
        ["TEAM SUPPORT"] = "TEAM SUPPORT",
        ["BOT BACKUP"] = "BOT BACKUP",
    },
    fr = {
        ["FIRST CHAOS"] = "PREMIER CHAOS",
        ["SHARD HUNTER"] = "CHASSEUR D'ÉCLATS",
        ["MOBILITY ACE"] = "AS DE LA MOBILITÉ",
        ["DAREDEVIL"] = "CASSE-COU",
        ["OVERDRIVE RIDER"] = "PILOTE SURCHARGE",
        ["MOMENTUM MASTER"] = "MAÎTRE DE L'ÉLAN",
        ["PARKOUR ACE"] = "AS DU PARCOURS",
        ["RIDGE LEGEND"] = "LÉGENDE DES CRÊTES",
        ["CLUTCH"] = "SURVIE EXTRÊME",
        ["TEAM SUPPORT"] = "SOUTIEN D'ÉQUIPE",
        ["BOT BACKUP"] = "RENFORT DU BOT",
    },
}

local CHALLENGE_SHORT = {
    en = {
        FIRST_SURVIVAL = "STAY ALIVE",
        SHARD_HUNT = "SHARDS",
        MOBILITY_MASTER = "PADS",
        DANGER_DANCE = "CLOSE CALL",
        MOMENTUM_3 = "MOMENTUM",
        FLOW_CHAIN = "FLOW",
        MIX_IT_UP = "VARIETY",
        CLASSIC_RIDGE = "RIDGE",
        TOWER_SUMMIT = "SUMMIT",
        CROSSROADS_HIGH = "OVERPASS",
        ORBITAL_HIGH = "REACTOR",
        HARBOR_HIGH = "GANTRY",
    },
    fr = {
        FIRST_SURVIVAL = "RESTE EN VIE",
        SHARD_HUNT = "ÉCLATS",
        MOBILITY_MASTER = "PADS",
        DANGER_DANCE = "RISQUE",
        MOMENTUM_3 = "ÉLAN",
        FLOW_CHAIN = "FLUIDITÉ",
        MIX_IT_UP = "VARIÉTÉ",
        CLASSIC_RIDGE = "CRÊTE",
        TOWER_SUMMIT = "SOMMET",
        CROSSROADS_HIGH = "PASSERELLE",
        ORBITAL_HIGH = "RÉACTEUR",
        HARBOR_HIGH = "PORTIQUE",
    },
}

local COACH_FR = {
    ["HOW TO PLAY  •  SURVIVE UNTIL 0  •  MOVE + JUMP  •  SHARDS = BONUS"] =
        "COMMENT JOUER  •  SURVIS JUSQU'À 0  •  BOUGE + SAUTE  •  ÉCLATS = BONUS",
    ["ROUND GOAL  •  SURVIVE UNTIL 0  •  AVOID RED/ORANGE WARNINGS"] =
        "OBJECTIF  •  SURVIS JUSQU'À 0  •  ÉVITE LES ALERTES ROUGES/ORANGE",
    ["VOTE  •  TAP THE CHAOS YOU WANT TO FACE"] =
        "VOTE  •  TOUCHE LE CHAOS QUE TU VEUX AFFRONTER",
    ["ROUND GOAL  •  SURVIVE UNTIL 0  •  AVOID THE HAZARD  •  SHARDS = BONUS"] =
        "OBJECTIF  •  SURVIS JUSQU'À 0  •  ÉVITE LE DANGER  •  ÉCLATS = BONUS",
    ["GET READY  •  SURVIVE UNTIL 0  •  WATCH THE HAZARD WARNING"] =
        "PRÉPARE-TOI  •  SURVIS JUSQU'À 0  •  REPÈRE L'ALERTE DU DANGER",
}

function CoreLocalization.language(localeId)
    local locale = string.lower(tostring(localeId or ""))
    if string.sub(locale, 1, 2) == "fr" then
        return "fr"
    end
    return "en"
end

function CoreLocalization.text(localeId, key, ...)
    local language = CoreLocalization.language(localeId)
    local value = (TEXT[language] and TEXT[language][key])
        or TEXT.en[key]
        or tostring(key)

    if select("#", ...) > 0 then
        return string.format(value, ...)
    end
    return value
end

function CoreLocalization.hazardName(localeId, disasterId)
    local language = CoreLocalization.language(localeId)
    local id = tostring(disasterId or "")
    local record = HAZARDS[language] and HAZARDS[language][id]
    record = record or HAZARDS.en[id]
    return record and record.name or nil
end

function CoreLocalization.hazardAction(localeId, disasterId)
    local language = CoreLocalization.language(localeId)
    local id = tostring(disasterId or "")
    local record = HAZARDS[language] and HAZARDS[language][id]
    record = record or HAZARDS.en[id]
    return record and record.action or nil
end

function CoreLocalization.hazardHint(localeId, disasterId)
    local language = CoreLocalization.language(localeId)
    local id = tostring(disasterId or "")
    local record = HAZARDS[language] and HAZARDS[language][id]
    record = record or HAZARDS.en[id]
    return record and record.hint or nil
end

function CoreLocalization.voteTactic(localeId, disasterId, compact)
    local pair = VOTE_TACTICS[disasterId]
    if not pair then return nil end
    local copy = pair[CoreLocalization.language(localeId)] or pair.en
    return copy[compact and 1 or 2]
end

function CoreLocalization.voteStyle(localeId, style)
    local key = VOTE_STYLE_KEYS[style]
    return key and CoreLocalization.text(localeId, key) or nil
end

function CoreLocalization.hazardTitle(localeId, disasterIds, fallback)
    if type(disasterIds) ~= "table" or #disasterIds == 0 then
        return fallback
    end

    local names = {}
    for _, id in ipairs(disasterIds) do
        table.insert(
            names,
            CoreLocalization.hazardName(localeId, id) or tostring(id)
        )
    end
    return table.concat(names, " + ")
end

function CoreLocalization.arenaName(localeId, arenaIdOrName, fallback)
    local record = arenaRecord(localeId, arenaIdOrName)
    return record and record.name or fallback
end

function CoreLocalization.arenaStrategy(localeId, arenaIdOrName, fallback)
    local record = arenaRecord(localeId, arenaIdOrName)
    return record and record.strategy or fallback
end

function CoreLocalization.arenaMechanicName(localeId, arenaIdOrName, fallback)
    local record = arenaRecord(localeId, arenaIdOrName)
    return record and record.mechanicName or fallback
end

function CoreLocalization.arenaMechanicHint(localeId, arenaIdOrName, fallback)
    local record = arenaRecord(localeId, arenaIdOrName)
    return record and record.mechanicHint or fallback
end

function CoreLocalization.arenaMechanicAction(localeId, arenaIdOrName, mode)
    if type(mode) ~= "string" then return nil end
    local language = CoreLocalization.language(localeId)
    local raw = tostring(arenaIdOrName or "")
    local id = ARENA_ALIASES[raw] or raw
    local localized = ARENA_ACTIONS[language] and ARENA_ACTIONS[language][id]
    local english = ARENA_ACTIONS.en[id]
    return (localized and localized[mode])
        or (english and english[mode])
        or nil
end

function CoreLocalization.questTitle(localeId, questId, fallback)
    local language = CoreLocalization.language(localeId)
    local id = tostring(questId or "")
    return (QUEST_TITLES[language] and QUEST_TITLES[language][id])
        or QUEST_TITLES.en[id]
        or fallback
end

function CoreLocalization.achievementTitle(localeId, achievementId, fallback)
    local language = CoreLocalization.language(localeId)
    local id = tostring(achievementId or "")
    local record = ACHIEVEMENT_COPY[language] and ACHIEVEMENT_COPY[language][id]
    record = record or ACHIEVEMENT_COPY.en[id]
    return record and record[1] or fallback
end

function CoreLocalization.achievementDescription(localeId, achievementId, fallback)
    local language = CoreLocalization.language(localeId)
    local id = tostring(achievementId or "")
    local record = ACHIEVEMENT_COPY[language] and ACHIEVEMENT_COPY[language][id]
    record = record or ACHIEVEMENT_COPY.en[id]
    return record and record[2] or fallback
end

function CoreLocalization.medal(localeId, medalName)
    local language = CoreLocalization.language(localeId)
    local key = tostring(medalName or "")
    return (MEDAL_COPY[language] and MEDAL_COPY[language][key])
        or MEDAL_COPY.en[key]
        or key
end

function CoreLocalization.challengeShort(localeId, challengeId, fallback)
    local language = CoreLocalization.language(localeId)
    local id = tostring(challengeId or "")
    return (CHALLENGE_SHORT[language] and CHALLENGE_SHORT[language][id])
        or CHALLENGE_SHORT.en[id]
        or fallback
end

-- Only station copy is translated; prompt activation, range and state stay native.
local TEAM_RELAY_FR = {
    ["ACTIVATE RECHARGE"] = "Activer la recharge",
    ["TEAM RELAY A"] = "Relais de groupe A",
    ["TEAM RELAY B"] = "Relais de groupe B",
    ["TEAM DASH\nREADY"] = "DASH DE GROUPE\nDISPONIBLE",
    ["TEAM DASH\nALLY HELPED"] = "DASH DE GROUPE\nALLIÉ AIDÉ",
    ["TEAM DASH\nRELAY USED"] = "DASH DE GROUPE\nRELAIS UTILISÉ",
}

function CoreLocalization.teamRelayCopy(value)
    return TEAM_RELAY_FR[value] or value
end

local BLAST_SHIELD_FR = {
    ["PROTECT TEAM"] = "Protéger l’équipe",
    ["BLAST SHIELD"] = "Bouclier anti-explosion",
    ["LINK SHIELDS"] = "Relier les boucliers",
    ["TEAM SHIELD\nHOLD TO ACTIVATE"] = "BOUCLIER D’ÉQUIPE\nMAINTIENS POUR ACTIVER",
    ["LINK AVAILABLE\nHOLD TO CONNECT"] = "LIAISON DISPONIBLE\nMAINTIENS POUR RELIER",
    ["ALLY ACTIVATED\nBLAST SHIELD"] = "BOUCLIER ACTIVÉ\nPAR UN ALLIÉ",
    ["BLAST SHIELD\nLESS BLAST DAMAGE"] = "BOUCLIER ACTIF\nEXPLOSIONS ATTÉNUÉES",
    ["TEAM SHIELD\nRECHARGING"] = "BOUCLIER D’ÉQUIPE\nRECHARGE",
    ["SHIELD OFFLINE\nUNSAFE FLOOR"] = "BOUCLIER HORS SERVICE\nSOL DANGEREUX",
    ["SHIELD OFFLINE\nLAVA: CLIMB"] = "BOUCLIER HORS SERVICE\nLAVE : MONTE",
    ["TEAM LINK ACTIVE\nLESS BLAST DAMAGE"] = "LIAISON ACTIVE\nEXPLOSIONS ATTÉNUÉES",
}

function CoreLocalization.blastShieldCopy(value)
    local fixed = BLAST_SHIELD_FR[value]
    if fixed then return fixed end
    local amount = string.match(value, "^SHIELD ACTIVE\n(%d+) HP SAVED$")
    if amount then return "BOUCLIER ACTIF\n" .. amount .. " PV PRÉSERVÉS" end
    amount = string.match(value, "^TEAM LINK ACTIVE\n(%d+) HP SAVED$")
    if amount then return "LIAISON ACTIVE\n" .. amount .. " PV PRÉSERVÉS" end
    return value
end

-- Server mechanic IDs are stable English tokens. Translate only the short
-- reward banner; do not change IDs used by analytics or gameplay state.
local MECHANIC_FEEDBACK_FR = {
    ["OVERDRIVE BOOST"] = "BOOST SURCHARGÉ",
    ["GRID CIRCUIT CLEAR"] = "CIRCUIT TERMINÉ",
    ["SKYRAIL SLIPSTREAM"] = "ÉLAN SKYRAIL",
    ["SKYRAIL CHAIN x2"] = "ENCHAÎNEMENT SKYRAIL x2",
    ["SKYRAIL ACE"] = "AS DU SKYRAIL",
    ["SKYRAIL ACE - SURGE READY"] = "AS SKYRAIL : ÉLAN PRÊT",
    ["ACE SURGE"] = "ÉLAN SKYRAIL RENFORCÉ",
    ["FLUX RELAY"] = "RELAIS DE FLUX",
    ["FLUX WEAVE x2"] = "ENCHAÎNEMENT FLUX x2",
    ["FLUX MASTER"] = "MAÎTRE DU FLUX",
    ["JUNCTION CUT"] = "COUPE D'AIGUILLAGE",
    ["MASTER JUNCTION CUT"] = "AIGUILLAGE MAÎTRE",
    ["HELIX FLOW"] = "FLUX HÉLICE",
    ["HELIX CHAIN x2"] = "CHAÎNE HÉLICE x2",
    ["ORBIT MASTER"] = "MAÎTRE DE L'ORBITE",
    ["ORBIT MASTER - PULSE READY"] = "ORBITE : PULSATION PRÊTE",
    ["MASTER ORBIT PULSE"] = "PULSATION ORBITALE MAÎTRE",
    ["ORBIT PULSE"] = "PULSATION ORBITALE",
    ["SQUALL RUN 1/2"] = "TRANSFERT PORTUAIRE 1/2",
    ["SQUALL RUN - BOOST READY"] = "TRANSFERT : BOOST PRÊT",
    ["SQUALL RUN BOOST"] = "TRANSFERT PORTUAIRE RENFORCÉ",
    ["SQUALL TRANSFER"] = "TRANSFERT PORTUAIRE",
    ["DASH RECHARGED"] = "DASH RECHARGÉ",
    ["DASH RESERVE"] = "DASH BONUS +1",
    ["TEAM DASH SHARED"] = "DASH PARTAGÉ",
    ["ALLY DASH SHARED"] = "ALLIÉ : DASH RECHARGÉ",
    ["ALLY DASH RESERVE"] = "ALLIÉ : DASH BONUS +1",
}

function CoreLocalization.mechanicFeedback(localeId, mechanicId)
    if type(mechanicId) ~= "string" then return "" end
    if CoreLocalization.language(localeId) == "fr" then
        return MECHANIC_FEEDBACK_FR[mechanicId] or mechanicId
    end
    return mechanicId
end

function CoreLocalization.coach(localeId, value)
    if value == nil then
        return nil
    end
    if CoreLocalization.language(localeId) == "fr" then
        return COACH_FR[value] or value
    end
    return value
end

return CoreLocalization
