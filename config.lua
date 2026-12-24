-- VIve la Fête – fireworks for VI:MP – settings
Config = {}

-- Who may start and stop a show (ACE object; VI:MP's default admins have command.announce)
Config.Permission = 'command.announce'

-- Length of a show in seconds (when /fireworks is given no number), and the most allowed
Config.DefaultSeconds = 300    -- 5 minutes
Config.MaxSeconds     = 3600   -- 1 hour

-- The game's firework burst: EXP_TAG_FIREWORK = 21 in GTA VI's explosion list (58 is only a small bang: heard, not seen)
Config.ExplosionType = 21
Config.BurstScale    = 1.0   -- size of each burst (Rockstar uses 0.5 to 1.0; 0 shows nothing)

-- Where the rockets burst, around the place the show was started: metres
Config.Spread    = 35.0    -- sideways
Config.MinHeight = 45.0    -- above the ground where the show started
Config.MaxHeight = 85.0

-- Bursts a second. VI:MP drops more than 8 a second from one player, so stay below that.
Config.MaxPerSecond = 6

-- What a rocket looks like: the game's own particle effects (all in its `core` asset)
Config.Effects = {
	asset      = 'core',
	trail      = 'ent_amb_fire_flare',     -- rising trail (looped, moved upwards)
	trailScale = 1.0,
	star       = 'ent_amb_fire_sparkler',  -- the sparks flying apart (looped, moved outwards)
	starScale  = 1.6,
	burst      = 'exp_air_grenade',        -- the flash in the air (one-shot)
	burstScale = 1.5,
	willow      = 'ent_amb_fire_sparkler', willowScale = 2.2,           -- willow: long, drooping sparks
	palm        = 'ent_amb_fire_flare',    palmScale   = 1.4,           -- palm: few thick burning arms
	strobe      = 'ent_amb_electric_sparks_lrg', strobeScale = 1.0,     -- strobe: crackling, blinking stars
}

-- How often each kind of rocket comes (0 = never). /fireworkstest <kind> shows one.
Config.Kinds = {
	peony = 5, chrysanthemum = 4, ring = 3, willow = 3, palm = 3, crossette = 2, strobe = 2, heart = 1, cat = 1,
}
Config.Colours = {          -- colour of the light (and of the sparks, if the effect takes a colour)
	{ 255, 60, 60 }, { 60, 140, 255 }, { 80, 255, 120 }, { 255, 215, 60 }, { 255, 90, 220 }, { 255, 255, 255 },
}
Config.RiseSeconds    = 1.2     -- time from the ground to the burst
Config.FlashSeconds   = 0.6     -- coloured light at the burst
Config.FlashRange     = 70.0
Config.FlashIntensity = 300.0   -- about 100 is dim, 1000 floods the area
Config.ViewDistance   = 800.0   -- players further away from the show don't draw it

-- The menu (/fireworks without a number)
Config.MenuMinutes = { 1, 5, 10, 15, 30, 60 }   -- the quick buttons
Config.KindOrder = { peony = 1, chrysanthemum = 2, ring = 3, willow = 4, palm = 5, crossette = 6, strobe = 7, heart = 8, cat = 9 }
Config.Language = 'auto'   -- 'auto' (German for a German game, else English), 'de', 'en'
