#include <amxmodx>
#include <fakemeta>
#include <hamsandwich>
#include <engine>
#include <reapi>
#include <xs>
#include <next_client_api>
#include <efk_core>
#include <efk_utils>

new const PLUGIN[] = "EFK: Ninja Knife"

#define KNIFE_CLASSNAME "weapon_next21_ninja"
#define KNIFE_MENUDESC  "KNIFE_NINJA_DESC"
#define KNIFE_CHATDESC  "KNIFE_NINJA_CHAT"

#define HP				90.0
#define GRAVITY			0.75
#define SPEED			255.0
#define MINDAMAGE		0.0
#define MAXDAMAGE		0.0

#define ABIL1_NAME		"Ninja"
#define ABIL1_CHARGE	7.143
#define ABIL2_NAME		"Shadow Orb"
#define ABIL2_CHARGE	7.143

#define Player[%1][%2]		g_player_data[%1 - 1][%2]
#define PlayerF[%1][%2]		g_player_data_f[%1 - 1][%2]

new const MODEL_V_KNIFE[] = "models/next21_efk/v_ninja_rift_v11.mdl"
new const MODEL_V_KNIFE_I[] = "models/next21_efk/v_ninja_knife_i_b02.mdl"
new const MODEL_P_KNIFE[] = "models/next21_efk/p_ninja_knife.mdl"

#define SOUND_KNIFE_HIT1	"next21_efk/ninja_knife_hit1.wav"
#define SOUND_KNIFE_STAB	"next21_efk/ninja_knife_stab.wav"
#define SOUND_KNIFE_HITWALL	"next21_efk/ninja_knife_hitwall1.wav"
#define SOUND_KNIFE_SLASH1	"next21_efk/ninja_knife_slash1.wav"
#define SOUND_KNIFE_SLASH2	"next21_efk/ninja_knife_slash2.wav"
#define SOUND_KNIFE_DEPLOY	"next21_efk/ninja_knife_deploy.wav"

#define HEAD_MODEL 		"models/GIB_Skull.mdl"

#define SOUND_UNINVIS		"next21_efk/ninja_uninvisible.wav"
#define SOUND_FAILABILITY	"next21_efk/fail_ability.wav"
#define SOUND_KAMUI			"next21_efk/kamui.wav"

#define CLASSNAME_FAKEPART	"next21_fakepart"
#define CLASSNAME_SHADOW_RIFT	"next21_ninja_shadow"
new const SPRITE_SHADOW_RIFT[] = "sprites/next21_efk/ninja_rift_v3.spr"
new const SPRITE_SHADOW_SHATTER[] = "sprites/next21_efk/ninja_shatter_v3.spr"
new const SPRITE_SHADOW_ORB[] = "sprites/next21_efk/ninja_shadow_orb_v2.spr"
new const SPRITE_SHADOW_IMPACT[] = "sprites/next21_efk/ninja_shadow_impact_v2.spr"
new const SPRITE_SHADOW_CUT[] = "sprites/next21_efk/ninja_shadow_cut_v2.spr"
new const SOUND_SHADOW_CAST[] = "next21_efk/ninja_shadow_cast_v2.wav"
new const SOUND_SHADOW_IMPACT[] = "next21_efk/ninja_shadow_impact_v2.wav"
#define SHADOW_BURST_FLAGS (TE_EXPLFLAG_NODLIGHTS | TE_EXPLFLAG_NOSOUND | TE_EXPLFLAG_NOPARTICLES)
#define CLASSNAME_SHADOW_ORB "next21_ninja_shadow_orb"
#define SHADOW_ORB_DISTANCE 400.0
#define SHADOW_ORB_SPEED 600.0
#define SHADOW_ORB_INTERVAL 0.01
#define SHADOW_ORB_FRAMES 24
#define SHADOW_ORB_SCALE 0.14
#define SHADOW_ORB_RADIUS 6.0

#define INVISTIME		7.0
#define SHADOW_RIFT_DISTANCE	100.0
#define SHADOW_RIFT_RANGE	700.0
#define SHADOW_RIFT_LIFE	10.0
#define SHADOW_RIFT_SPREAD_TIME	0.3
#define SHADOW_RIFT_THINK_INTERVAL	0.02
#define SHADOW_FADE_TIME	0.45
#define SHADOW_AIM_INTERVAL	0.05
#define SHADOW_AIM_RADIUS		96.0
#define SHADOW_JUMP_COOLDOWN	0.1
#define SHADOW_RIFT_FRAMES	24
#define SHADOW_RIFT_FPS		16.0
#define SHADOW_RIFT_SCALE	0.40
#define SHADOW_RIFT_FOOT_OFFSET	36.0
#define SHADOW_FOV_BOOST		8.0
#define SHADOW_FOV_EXPAND_TIME	0.20
#define SHADOW_FOV_RETURN_TIME	0.30
#define SHADOW_FOV_INTERVAL	0.01
#define SHADOW_ATTACK_LEAD_TIME	0.10
#define SHADOW_VIEW_ANIM_TIME	0.60
#define SHADOW_COMBO_WINDOW		1.30

#define MODE_LASTMOVE		0
#define MODE_FOLLOW		1

#define TIME_FAKE		10.0

enum _:ViewSeq
{
	VIEW_SEQ_IDLE,
	VIEW_SEQ_RIFT_RELEASE = 8,
	VIEW_SEQ_RIFT_CLEAVE,
	VIEW_SEQ_RIFT_SLICE,
	VIEW_SEQ_RIFT_DROP
}

new const SHADOW_COMBO[] = { VIEW_SEQ_RIFT_CLEAVE, VIEW_SEQ_RIFT_SLICE, VIEW_SEQ_RIFT_DROP }

enum _:NinjaModeType
{
	NINJA_MODE_INVISION,
	NINJA_MODE_KAMUI,
	NINJA_MODE_SHADOW
}

new const SZ_INFO_TARGET[]			= "info_target"
new const NINJA_MODE_NAMES[][] =
{
	"Invision",
	"Kamui",
	"Glitch Rift"
}

#define var_fakeowner				var_iuser2
#define var_shadow_endtime			var_fuser1
#define var_shadow_spread_starttime	var_fuser2
#define var_shadow_spread_endtime	var_fuser3
#define var_shadow_hulltime		var_fuser4
#define var_shadow_startorigin		var_vuser1
#define var_shadow_endorigin		var_vuser2
#define var_shadow_phase			var_iuser3

enum _:Player_Properties
{
	bool:IsAlive,
	Knife,
	Team,
	Mode,
	FakeSeq,
	FakeMode,
	FakeSkeleton,
	FakeShell,
	FakeKnife,
	FakeHat,
	CanSwap,
	ShadowAimedRift,
	ShadowPendingRift,
	ShadowComboStep,
	bool:ShadowUsePressed,
	bool:ShadowFovClient,
	bool:ShadowFovReturning,
	bool:ShadowAttackStarted
}

enum _:Player_Properties_F
{
	Float:InvisibleTime,
	Float:FakeVelocity[3],
	Float:FakeModeDelay,
	Float:FakeSolidDelay,
	Float:FakeInvisTimeDelay,
	Float:FakeRenderDalay,
	Float:FakeAttackDalay,
	Float:FakeStepDelay,
	Float:ShadowAimTime,
	Float:ShadowLastExpiry,
	Float:ShadowJumpTime,
	Float:ShadowComboEndTime,
	Float:ShadowFovEndTime,
	Float:ShadowFovUpdateTime,
	Float:ShadowFovBase,
	Float:ShadowFovFrom,
	Float:ShadowPendingEndTime
}

new g_iKnifeId,
g_player_data[MAX_PLAYERS][Player_Properties], Float:g_player_data_f[32][Player_Properties_F],
Float:g_vShadowRiftOrigins[MAX_PLAYERS + 1][3][3], bool:g_bShadowRiftPositionValid[MAX_PLAYERS + 1][3],
sprIllusion, g_pKnifeVStr, g_pKnifeInvisVStr, g_pKnifePMdl,
g_pShadowShatter, g_pShadowImpact, g_pShadowCut, g_pShadowBeam

public plugin_precache()
{
	g_pKnifeVStr = engfunc(EngFunc_AllocString, MODEL_V_KNIFE)
	g_pKnifeInvisVStr = engfunc(EngFunc_AllocString, MODEL_V_KNIFE_I)
	precache_model(MODEL_V_KNIFE)
	precache_model(MODEL_V_KNIFE_I)
	g_pKnifePMdl = precache_model(MODEL_P_KNIFE)
	precache_model(SPRITE_SHADOW_RIFT)
	g_pShadowShatter = precache_model(SPRITE_SHADOW_SHATTER)
	precache_model(SPRITE_SHADOW_ORB)
	g_pShadowImpact = precache_model(SPRITE_SHADOW_IMPACT)
	g_pShadowCut = precache_model(SPRITE_SHADOW_CUT)
	g_pShadowBeam = precache_model("sprites/laserbeam.spr")
	precache_sound(SOUND_SHADOW_CAST)
	precache_sound(SOUND_SHADOW_IMPACT)

	precache_sound(SOUND_KNIFE_HIT1)
	precache_sound(SOUND_KNIFE_STAB)
	precache_sound(SOUND_KNIFE_HITWALL)
	precache_sound(SOUND_KNIFE_SLASH1)
	precache_sound(SOUND_KNIFE_SLASH2)
	precache_sound(SOUND_KNIFE_DEPLOY)

	precache_sound(SOUND_UNINVIS)
	precache_sound(SOUND_FAILABILITY)
	precache_sound(SOUND_KAMUI)

	sprIllusion = precache_model("sprites/next21_efk/illusion_destroy.spr")

	precache_generic(fmt("sprites/%s.txt", KNIFE_CLASSNAME))
}

public plugin_init()
{
	register_plugin(PLUGIN, EFK_VERSION, "Next21 Team")

	g_iKnifeId = kc_register_knife(KNIFE_CLASSNAME, KNIFE_MENUDESC, KNIFE_CHATDESC,
		g_pKnifeVStr, engfunc(EngFunc_AllocString, MODEL_P_KNIFE),
		g_pKnifePMdl, HP, GRAVITY, SPEED, MINDAMAGE, MAXDAMAGE)

	if (g_iKnifeId < 0)
		set_fail_state("[%s] error registration", PLUGIN)

	kc_register_ability1(g_iKnifeId, ABIL1_NAME, ABIL1_CHARGE)
	kc_register_ability2(g_iKnifeId, ABIL2_NAME, ABIL2_CHARGE)
	kc_knife_set_flags(g_iKnifeId, KNFF_ABIL1_TOGGLEABLE)
	kc_knife_set_charge_boost_coeff(g_iKnifeId, 0.25)

	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit1.wav", SOUND_KNIFE_HIT1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit2.wav", SOUND_KNIFE_HIT1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit3.wav", SOUND_KNIFE_HIT1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hit4.wav", SOUND_KNIFE_HIT1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_stab.wav", SOUND_KNIFE_STAB)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_hitwall1.wav", SOUND_KNIFE_HITWALL)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_slash1.wav", SOUND_KNIFE_SLASH1)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_slash2.wav", SOUND_KNIFE_SLASH2)
	kc_knife_set_sound(g_iKnifeId, "weapons/knife_deploy1.wav", SOUND_KNIFE_DEPLOY)

	RegisterHam(Ham_Spawn, "player", "fw_PlayerSpawn", 1)
	RegisterHam(Ham_Player_PostThink, "player", "fw_PostThink", 1)
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_knife", "fw_PrePrimaryAttack")
	RegisterHam(Ham_Weapon_SecondaryAttack, "weapon_knife", "fw_PreSecondaryAttack")
	RegisterHam(Ham_Killed, "player", "fw_PlayerKilled")
	RegisterHookChain(RG_CSGameRules_CleanUpMap, "RG_CSGameRules_CleanUpMap_Post", true)

	register_impulse(100, "fw_PlayerFlashlight")

	register_forward(FM_EmitSound, "fw_EmitSound")
	register_forward(FM_AddToFullPack, "fw_ShadowFullPack_Post", true)
}

public client_putinserver(iPlayer)
{
	PlayerF[iPlayer][ShadowFovEndTime] = 0.0
	Player[iPlayer][IsAlive] = false
	Player[iPlayer][Team] = 0
	Player[iPlayer][Mode] = NINJA_MODE_INVISION
	Player[iPlayer][ShadowPendingRift] = 0
	Player[iPlayer][ShadowUsePressed] = false
	PlayerF[iPlayer][ShadowJumpTime] = 0.0
}

public client_disconnected(iPlayer)
{
	PlayerF[iPlayer][ShadowFovEndTime] = 0.0
	Player[iPlayer][IsAlive] = false
	Player[iPlayer][Team] = 0
	shadow_remove_owned(iPlayer)

	if (Player[iPlayer][FakeSkeleton])
		fakeplayer_think(Player[iPlayer][FakeSkeleton])
}

public fw_PlayerSpawn(iPlayer)
{
	if (is_user_alive(iPlayer))
	{
		shadow_reset_fov(iPlayer)
		Player[iPlayer][IsAlive] = true
		PlayerF[iPlayer][FakeRenderDalay] = 0.0
		PlayerF[iPlayer][InvisibleTime] = 0.0
		PlayerF[iPlayer][ShadowJumpTime] = 0.0
		Player[iPlayer][ShadowUsePressed] = false
		shadow_remove_owned(iPlayer)

		if (Player[iPlayer][Knife] == g_iKnifeId)
			ninja_update_ability_target(iPlayer)

		if (Player[iPlayer][FakeSkeleton])
			fakeplayer_think(Player[iPlayer][FakeSkeleton])
	}
}

new const Float:STEP_DELAY = 0.308333333334
new const STEP_SOUNDS[][] = {
	"player/pl_step1.wav",
	"player/pl_step2.wav",
	"player/pl_step3.wav",
	"player/pl_step4.wav"
}

public fw_PostThink(iPlayer)
{
	if (!Player[iPlayer][IsAlive] || Player[iPlayer][Knife] != g_iKnifeId)
		return HAM_IGNORED

	new Float:fGameTime = get_gametime()
	shadow_update_fov(iPlayer, fGameTime)
	if (Player[iPlayer][Mode] == NINJA_MODE_SHADOW)
	{
		new iUseButton = fGameTime < kc_player_get_swap(iPlayer) ? IN_RELOAD : IN_USE
		if (!(get_entvar(iPlayer, var_button) & iUseButton))
			Player[iPlayer][ShadowUsePressed] = false

		if (!Player[iPlayer][ShadowPendingRift] && fGameTime >= PlayerF[iPlayer][ShadowAimTime]
			&& fGameTime < PlayerF[iPlayer][ShadowLastExpiry])
		{
			PlayerF[iPlayer][ShadowAimTime] = fGameTime + SHADOW_AIM_INTERVAL
			Player[iPlayer][ShadowAimedRift] = shadow_can_jump(iPlayer) ? shadow_get_jump_target(iPlayer) : 0
		}

		return HAM_IGNORED
	}

	static iPlayerSeq, iFakeModeButton, iSwapButton

	if (fGameTime < kc_player_get_swap(iPlayer))
	{
		iFakeModeButton = IN_RELOAD
		iSwapButton = IN_USE
	}
	else
	{
		iFakeModeButton = IN_USE
		iSwapButton = IN_RELOAD
	}

	if (PlayerF[iPlayer][FakeRenderDalay] > 0.0 && PlayerF[iPlayer][FakeRenderDalay] <= fGameTime)
	{
		if (Player[iPlayer][FakeSkeleton])
		{
			set_entvar(Player[iPlayer][FakeShell], var_renderamt, 16.0)
			set_entvar(Player[iPlayer][FakeShell], var_rendermode, kRenderNormal)
		}
		PlayerF[iPlayer][FakeRenderDalay] = 0.0

		if (pev(iPlayer, pev_viewmodel) != g_pKnifeInvisVStr)
		{
			PlayerF[iPlayer][InvisibleTime] = 0.0
			engfunc(EngFunc_EmitSound, iPlayer, CHAN_STATIC, SOUND_UNINVIS, 1.0, ATTN_NORM, 0, PITCH_NORM)
		}
		else
			kc_player_invision(iPlayer, INVISTIME, Player[iPlayer][FakeSkeleton], 0)
	}

	static iFakeSkeleton
	iFakeSkeleton = Player[iPlayer][FakeSkeleton]

	if (!iFakeSkeleton)
		return HAM_IGNORED

	static iSeq
	iSeq = get_entvar(iFakeSkeleton, var_sequence)
	if (iSeq == 6 || iSeq == 7 || iSeq == 16 || iSeq == 17)
	{
		if (PlayerF[iPlayer][FakeStepDelay] < fGameTime
			&& get_entvar(iFakeSkeleton, var_flags) & FL_ONGROUND)
			{
				PlayerF[iPlayer][FakeStepDelay] = fGameTime + STEP_DELAY
				emit_sound(iFakeSkeleton, CHAN_BODY, STEP_SOUNDS[random(4)], 1.0, ATTN_IDLE, 0, PITCH_NORM)
			}
	}

	if (PlayerF[iPlayer][FakeModeDelay] < fGameTime)
	{
		if ((get_entvar(iPlayer, var_button) & iFakeModeButton) && !kc_player_in_silence(iPlayer))
		{
			PlayerF[iPlayer][FakeModeDelay] = fGameTime + 0.25
			Player[iPlayer][FakeMode] = Player[iPlayer][FakeMode] == MODE_LASTMOVE ? MODE_FOLLOW : MODE_LASTMOVE
		}
	}

	if (Player[iPlayer][CanSwap] && PlayerF[iPlayer][InvisibleTime] == 0.0 && (get_entvar(iPlayer, var_button) & iSwapButton)
		&& kc_player_get_capture(iPlayer) == CAPTURE_NONE && !kc_player_in_silence(iPlayer))
	{
		static seq
		iPlayerSeq = get_entvar(iPlayer, var_gaitsequence)

		switch (iPlayerSeq)
		{
			case 1: seq = 0 // idle
			case 2: seq = 2 // crouch_idle
			case 3: seq = 4 // walk
			case 4: seq = 6 // run
			case 5: seq = 8 // crouch_run
			default: seq = -1
		}

		if (seq != -1)
		{
			new Float:vOrigin[2][3], Float:vVelocity[3], Float:vAngles[2][3], blend[2]

			get_entvar(iPlayer, var_origin, vOrigin[0])
			get_entvar(iFakeSkeleton, var_origin, vOrigin[1])

			get_entvar(iPlayer, var_velocity, PlayerF[iPlayer][FakeVelocity])
			get_entvar(iFakeSkeleton, var_velocity, vVelocity)

			vAngles[0][0] = 0.0
			vAngles[0][1] = get_member(iPlayer, m_flGaityaw)
			vAngles[0][2] = 0.0

			get_entvar(iFakeSkeleton, var_angles, vAngles[1])

			pev(iPlayer, pev_blending, blend)

			if (blend[0] <= 128)
			{
				blend[0] = min(blend[0], 127)
				set_pev(iFakeSkeleton, pev_blending_0, blend[0] * 2)
			}
			else
			{
				set_pev(iFakeSkeleton, pev_blending_0, (blend[0] - 128) * 2)
				seq++
			}

			if ((iPlayerSeq == 2 || iPlayerSeq == 5) && Player[iPlayer][FakeSeq] != 2 && Player[iPlayer][FakeSeq] != 5)
			{
				vOrigin[1][2] += 18.0

				engfunc(EngFunc_SetSize, iFakeSkeleton, {-16.0, -16.0, -18.0 }, { 16.0,  16.0,  32.0 })
			}
			else if ((Player[iPlayer][FakeSeq] == 2 || Player[iPlayer][FakeSeq] == 5) && iPlayerSeq != 2 && iPlayerSeq != 5)
			{
				set_entvar(iPlayer, var_flags, get_entvar(iPlayer, var_flags) | FL_DUCKING)
				engfunc(EngFunc_SetSize, iPlayer, {-16.0, -16.0, -18.0 }, { 16.0,  16.0,  32.0 })

				engfunc(EngFunc_SetSize, iFakeSkeleton, {-16.0, -16.0, -36.0 }, { 16.0,  16.0,  36.0 })
			}

			engfunc(EngFunc_SetOrigin, iFakeSkeleton, vOrigin[0])
			engfunc(EngFunc_SetOrigin, iPlayer, vOrigin[1])

			set_entvar(iFakeSkeleton, var_origin, vOrigin[0])
			set_entvar(iPlayer, var_origin, vOrigin[1])
			set_entvar(iFakeSkeleton, var_angles, vAngles[0])
			set_entvar(iFakeSkeleton, var_sequence, seq)
			set_entvar(iFakeSkeleton, var_framerate, (iPlayerSeq == 3 ? 2.0 : 1.0))

			set_entvar(iPlayer, var_velocity, vVelocity)
			set_entvar(iPlayer, var_angles, vAngles[1])
			set_entvar(iPlayer, var_fixangle, 1)

			checkstuck(iPlayer)

			Player[iPlayer][FakeSeq] = iPlayerSeq
			Player[iPlayer][CanSwap] = 0
		}
	}

	if (PlayerF[iPlayer][FakeSolidDelay] && PlayerF[iPlayer][FakeSolidDelay] <= fGameTime)
	{
		set_entvar(iFakeSkeleton, var_solid, SOLID_BBOX)
		set_entvar(iFakeSkeleton, var_gravity, GRAVITY)

		PlayerF[iPlayer][FakeSolidDelay] = 0.0

		new Float:vMins[3], Float:vMaxs[3]
		get_entvar(iFakeSkeleton, var_mins, vMins)
		get_entvar(iFakeSkeleton, var_maxs, vMaxs)

		engfunc(EngFunc_SetSize, iFakeSkeleton, vMins, vMaxs)
	}

	if (!PlayerF[iPlayer][FakeAttackDalay])
	{
		if (Player[iPlayer][FakeMode] == MODE_FOLLOW)
		{
			static blend[2], seq, Float:vecAngles[3]
			pev(iPlayer, pev_blending, blend)
			iPlayerSeq = get_entvar(iPlayer, var_gaitsequence)

			switch (iPlayerSeq)
			{
				case 1: seq = 0 // idle
				case 2: seq = 2 // crouch_idle
				case 3: seq = 4 // walk
				case 4: seq = 6 // run
				case 5: seq = 8 // crouch_run
				default: seq = -1
			}

			if (seq != -1)
			{
				get_entvar(iPlayer, var_velocity, PlayerF[iPlayer][FakeVelocity])

				if (blend[0] <= 128)
				{
					blend[0] = min(blend[0], 127)
					set_pev(iFakeSkeleton, pev_blending_0, blend[0] * 2)
				}
				else
				{
					set_pev(iFakeSkeleton, pev_blending_0, (blend[0] - 128) * 2)
					seq++
				}

				vecAngles[0] = 0.0
				vecAngles[1] = get_member(iPlayer, m_flGaityaw)
				vecAngles[2] = 0.0

				if (Player[iPlayer][FakeSeq] != iPlayerSeq)
				{
					if ((iPlayerSeq == 2 || iPlayerSeq == 5) && Player[iPlayer][FakeSeq] != 2 && Player[iPlayer][FakeSeq] != 5)
					{
						new Float:vOrigin[3]
						get_entvar(iFakeSkeleton, var_origin, vOrigin)
						vOrigin[2] -= 18.0
						engfunc(EngFunc_SetOrigin, iFakeSkeleton, vOrigin)
						set_entvar(iFakeSkeleton, var_origin, vOrigin)
						engfunc(EngFunc_SetSize, iFakeSkeleton, {-16.0, -16.0, -18.0 }, { 16.0,  16.0,  32.0 })
					}
					else if ((Player[iPlayer][FakeSeq] == 2 || Player[iPlayer][FakeSeq] == 5) && iPlayerSeq != 2 && iPlayerSeq != 5)
					{
						new Float:vOrigin[3]
						get_entvar(iFakeSkeleton, var_origin, vOrigin)
						vOrigin[2] += 18.0
						engfunc(EngFunc_SetOrigin, iFakeSkeleton, vOrigin)
						set_entvar(iFakeSkeleton, var_origin, vOrigin)
						engfunc(EngFunc_SetSize, iFakeSkeleton, {-16.0, -16.0, -36.0 }, { 16.0,  16.0,  36.0 })

						checkstuck(iPlayer)
					}

					set_entvar(iFakeSkeleton, var_frame, 0.0)

					Player[iPlayer][FakeSeq] = iPlayerSeq
				}

				set_entvar(iFakeSkeleton, var_angles, vecAngles)
				set_entvar(iFakeSkeleton, var_sequence, seq)
				set_entvar(iFakeSkeleton, var_framerate, (iPlayerSeq == 3 ? 2.0 : 1.0))
			}
		}
	}
	else if (PlayerF[iPlayer][FakeAttackDalay] <= fGameTime)
	{
		set_entvar(iFakeSkeleton, var_sequence, get_entvar(iFakeSkeleton, var_sequence) - 10)
		set_entvar(iFakeSkeleton, var_framerate, (iPlayerSeq == 3 ? 2.0 : 1.0))

		PlayerF[iPlayer][FakeAttackDalay] = 0.0
	}

	static Float:vVelocity[3]
	get_entvar(iFakeSkeleton, var_velocity, vVelocity)
	PlayerF[iPlayer][FakeVelocity][2] = vVelocity[2]
	set_entvar(iFakeSkeleton, var_velocity, PlayerF[iPlayer][FakeVelocity])

	return HAM_IGNORED
}

public fw_PrePrimaryAttack(iWeapon)
{
	if (GetHamReturnStatus() == HAM_SUPERCEDE)
		return HAM_SUPERCEDE

	if (is_nullent(iWeapon))
		return HAM_IGNORED

	new iPlayer = get_member(iWeapon, m_pPlayer)

	if (!Player[iPlayer][IsAlive])
		return HAM_IGNORED

	if (Player[iPlayer][Knife] != g_iKnifeId)
		return HAM_IGNORED

	if (Player[iPlayer][Mode] == NINJA_MODE_KAMUI && PlayerF[iPlayer][InvisibleTime] > 0.0)
	{
		kc_player_uninvision(iPlayer)
		set_member(iWeapon, m_Weapon_flNextPrimaryAttack, 0.35)
		set_member(iWeapon, m_Weapon_flNextSecondaryAttack, 0.35)
		return HAM_SUPERCEDE
	}

	return HAM_IGNORED
}

public fw_PreSecondaryAttack(iWeapon)
{
	if (GetHamReturnStatus() == HAM_SUPERCEDE)
		return HAM_SUPERCEDE

	if (is_nullent(iWeapon))
		return HAM_IGNORED

	new iPlayer = get_member(iWeapon, m_pPlayer)

	if (!Player[iPlayer][IsAlive])
		return HAM_IGNORED

	if (Player[iPlayer][Knife] != g_iKnifeId)
		return HAM_IGNORED

	if (Player[iPlayer][Mode] == NINJA_MODE_KAMUI && PlayerF[iPlayer][InvisibleTime] > 0.0)
	{
		kc_player_uninvision(iPlayer)
		set_member(iWeapon, m_Weapon_flNextPrimaryAttack, 0.35)
		set_member(iWeapon, m_Weapon_flNextSecondaryAttack, 0.35)
		return HAM_SUPERCEDE
	}

	if (Player[iPlayer][Mode] == NINJA_MODE_SHADOW)
		return HAM_IGNORED

	if (kc_player_in_silence(iPlayer))
		return HAM_IGNORED

	if (!kc_player_is_abil1_ready(iPlayer))
		return HAM_IGNORED

	if (!pev(iPlayer, pev_maxspeed))
		return HAM_IGNORED

	if (pev(iPlayer, pev_viewmodel) != g_pKnifeVStr)
		return HAM_IGNORED

	if (!check_stab_hit(iPlayer))
	{
		set_member(iPlayer, m_flNextAttack, 1.0)
		kc_player_set_view_anim(iPlayer, VIEW_SEQ_IDLE)

		return HAM_SUPERCEDE
	}

	return HAM_IGNORED
}

public fw_PlayerKilled(iVictim)
{
	shadow_reset_fov(iVictim)
	Player[iVictim][IsAlive] = false
	PlayerF[iVictim][FakeRenderDalay] = 0.0
	shadow_remove_owned(iVictim)

	if (Player[iVictim][FakeSkeleton])
		fakeplayer_think(Player[iVictim][FakeSkeleton])
}

public efk_player_change_team(iPlayer, iTeam)
{
	Player[iPlayer][Team] = iTeam
	Player[iPlayer][ShadowPendingRift] = 0
	shadow_remove_owned(iPlayer)
}

public fw_FakeDamage(iEnt, iInflictor, iAttacker)
{
	if (is_nullent(iEnt))
		return HAM_IGNORED

	if (get_entvar(iEnt, var_impulse) != IMPULSE_FAKEPLAYER)
		return HAM_IGNORED

	for (new i = 1; i <= MaxClients; i++)
	{
		if (iEnt != Player[i][FakeSkeleton])
			continue

		if (is_entity_player(iAttacker))
		{
			if (iAttacker != i && Player[iAttacker][Team] == Player[i][Team])
				return HAM_SUPERCEDE

			if (iAttacker == iInflictor && Player[iAttacker][Team] != Player[i][Team] &&
				kc_player_get_vision(iAttacker) != VISION_BLIND && !kc_player_in_freeze(iAttacker) && !kc_player_in_chill(iAttacker))
			{
				send_msg_ScreenFade((1<<12), (1<<8), (1<<4), {255, 255, 255}, 100, MSG_ONE, _, iAttacker)
			}
		}

		new Float:vOrigin[3]
		get_entvar(iEnt, var_origin, vOrigin)

		send_msg_TE_SPRITE(vOrigin, sprIllusion, 8, 100)

		Player[i][FakeSkeleton] = 0
		Player[i][FakeShell] = 0
		Player[i][FakeKnife] = 0
		Player[i][FakeHat] = 0

		Player[i][CanSwap] = 0

		kc_invision_unfake(i)
	}

	new iPartEnt = NULLENT
	while ((iPartEnt = rg_find_ent_by_aiment(iPartEnt, CLASSNAME_FAKEPART, iEnt)))
		rg_remove_entity(iPartEnt)

	return HAM_IGNORED
}

public fakeplayer_think(iEnt)
{
	new iPartEnt = NULLENT
	while ((iPartEnt = rg_find_ent_by_aiment(iPartEnt, CLASSNAME_FAKEPART, iEnt)))
		rg_remove_entity(iPartEnt)

	new Float:vOrigin[3]
	get_entvar(iEnt, var_origin, vOrigin)

	send_msg_TE_SPRITE(vOrigin, sprIllusion, 8, 100)

	new iOwner = get_entvar(iEnt, var_fakeowner)

	Player[iOwner][FakeSkeleton] = 0
	Player[iOwner][FakeShell] = 0
	Player[iOwner][FakeKnife] = 0
	Player[iOwner][FakeHat] = 0

	Player[iOwner][CanSwap] = 0

	kc_invision_unfake(iOwner)

	rg_remove_entity(iEnt)
}

public fakeplayer_touch(iEnt, iOther)
{
	if (!iEnt)
		return HC_CONTINUE

	new iOwner = get_entvar(iEnt, var_fakeowner)

	if (is_entity_player(iOther))
	{
		if (PlayerF[iOwner][FakeSolidDelay])
			PlayerF[iOwner][FakeSolidDelay] = get_gametime() + 0.1
	}
	else
	{
		if (get_entvar(iOther, var_impulse) == IMPULSE_FIELD_WALL)
		{
			if (Player[get_entvar(iOther, var_owner)][Team] != Player[iOwner][Team])
				fakeplayer_think(iEnt)
		}
	}

	return HC_CONTINUE
}

public fw_PlayerFlashlight(iPlayer)
{
	if (Player[iPlayer][Knife] != g_iKnifeId)
		return PLUGIN_CONTINUE

	if (Player[iPlayer][IsAlive])
		ninja_cycle_mode(iPlayer)

	return PLUGIN_HANDLED
}

public efk_ability_toggle(iPlayer)
{
	return Player[iPlayer][Knife] == g_iKnifeId ? PLUGIN_HANDLED : PLUGIN_CONTINUE
}

ninja_cycle_mode(iPlayer)
{
	shadow_reset_fov(iPlayer)
	shadow_remove_orbs(iPlayer)
	PlayerF[iPlayer][ShadowComboEndTime] = 0.0
	if (PlayerF[iPlayer][InvisibleTime] > 0.0)
		kc_player_uninvision(iPlayer)

	if (Player[iPlayer][FakeSkeleton])
		fakeplayer_think(Player[iPlayer][FakeSkeleton])

	Player[iPlayer][ShadowUsePressed] = false
	Player[iPlayer][ShadowPendingRift] = 0
	Player[iPlayer][Mode] = (Player[iPlayer][Mode] + 1) % 3
	Player[iPlayer][ShadowAimedRift] = 0
	ninja_update_ability_target(iPlayer)
}

public fw_EmitSound(iEnt, channel, const sample[])
{
	if (1 <= iEnt <= MaxClients && (Player[iEnt][FakeSkeleton] || Player[iEnt][ShadowAimedRift])
		&& equal(sample, "common/wpn_denyselect.wav"))
		return FMRES_SUPERCEDE

	return FMRES_IGNORED
}

public fw_ShadowFullPack_Post(es, e, ent, host, hostflags, player)
{
	if (player || !ent || !(1 <= host <= MaxClients) || ent != Player[host][ShadowAimedRift]
		|| get_entvar(ent, var_impulse) != IMPULSE_NINJA_SHADOW
		|| get_entvar(ent, var_owner) != host)
		return FMRES_IGNORED

	// The second half of the sprite holds matching frames with a cyan reticle.
	set_es(es, ES_Frame, Float:get_entvar(ent, var_frame) + float(SHADOW_RIFT_FRAMES))
	if (Player[host][ShadowPendingRift] == ent)
		set_es(es, ES_Scale, Float:get_entvar(ent, var_scale) * 1.12)
	return FMRES_IGNORED
}

public efk_charge_draw_pre(iPlayer, iSubject, iKnifeId)
{
	if (iKnifeId != g_iKnifeId)
		return PLUGIN_CONTINUE

	new iMode = Player[iSubject][Mode]
	new bool:bSilenced = kc_player_in_silence(iSubject)
	if (bSilenced && iMode == NINJA_MODE_SHADOW)
		return PLUGIN_CONTINUE

	new szHints[128], szAbility[64] = " "
	if (iMode == NINJA_MODE_SHADOW)
	{
		if (shadow_has_rifts(iSubject))
			copy(szAbility, charsmax(szAbility), "Teleport to rift (E)")
		else
			formatex(szAbility, charsmax(szAbility), "%s (E) (%dpt)", ABIL2_NAME,
				floatround(kc_player_get_abil2_charge(iSubject), floatround_floor))
	}
	else if (Player[iSubject][FakeSkeleton] && PlayerF[iSubject][InvisibleTime] <= 0.0)
	{
		new iLen = formatex(szHints, charsmax(szHints), "%L^n", iPlayer,
			Player[iSubject][FakeMode] == MODE_FOLLOW ? "FAKE_MODE_FOLLOW" : "FAKE_MODE_LASTMOVE")
		if (Player[iSubject][CanSwap])
		{
			if (bSilenced)
				add(szHints, charsmax(szHints), "...NO SIGNAL...^n")
			else
				formatex(szHints[iLen], charsmax(szHints) - iLen, "%L^n", iPlayer, "FAKE_SWAP")
		}
	}

	// Negative Y anchors the bottom. Reserve the row below Mode even without an orb.
	set_hudmessage(255, 255, 255, 0.01, -0.75, 0, 0.0, 1.2, 0.0, 0.0, HUDCHANNEL_ALTABILITY)
	if (!bSilenced)
		show_hudmessage(iPlayer, "%sMode: %s (F)^n%s", szHints, NINJA_MODE_NAMES[iMode], szAbility)
	else if (szHints[0])
		show_hudmessage(iPlayer, "%s", szHints)

	return PLUGIN_HANDLED
}

public efk_status_draw(iPlayer, iSubject, iKnifeId)
{
	if (iKnifeId != g_iKnifeId)
		return PLUGIN_CONTINUE

	if (PlayerF[iSubject][InvisibleTime] > 0.0)
	{
		set_hudmessage(255, 255, 255, -1.0, -0.30, 0, 0.0, 0.1, 0.1, 0.0, HUDCHANNEL_STATUS)
		show_hudmessage(iPlayer, "%L", iPlayer, Player[iSubject][Mode] == NINJA_MODE_KAMUI ? "KAMUI_TIMER" : "INVISION_TIMER",
			floatmax(0.0, PlayerF[iSubject][InvisibleTime] - get_gametime()))
	}

	return PLUGIN_CONTINUE
}

public efk_change_knife_core_post(iPlayer, iKnifeId)
{
	shadow_reset_fov(iPlayer)
	if (Player[iPlayer][Knife] == g_iKnifeId && iKnifeId != g_iKnifeId && PlayerF[iPlayer][InvisibleTime] > 0.0)
		kc_player_uninvision(iPlayer)

	Player[iPlayer][Knife] = iKnifeId
	PlayerF[iPlayer][FakeRenderDalay] = 0.0

	if (iKnifeId != g_iKnifeId)
		shadow_remove_owned(iPlayer)
	else
		ninja_update_ability_target(iPlayer)

	if (Player[iPlayer][FakeSkeleton])
		fakeplayer_think(Player[iPlayer][FakeSkeleton])
}

public efk_uninvisible(iPlayer)
{
	PlayerF[iPlayer][InvisibleTime] = 0.0
	engfunc(EngFunc_EmitSound, iPlayer, CHAN_STATIC, SOUND_UNINVIS, 1.0, ATTN_NORM, 0, PITCH_NORM)

	if (Player[iPlayer][Mode] == NINJA_MODE_KAMUI)
	{
		kc_player_unset_game_flag(iPlayer, PLGF_IN_UNABILITY)
		set_entvar(iPlayer, var_solid, SOLID_SLIDEBOX)
	}

	if (Player[iPlayer][IsAlive] && Player[iPlayer][Knife] == g_iKnifeId)
	{
		if (pev(iPlayer, pev_viewmodel) == g_pKnifeInvisVStr)
			set_pev(iPlayer, pev_viewmodel, g_pKnifeVStr)
	}
}

public efk_crosshair_draw_pre(iPlayer, iTarget, &AbilityType:iAbilType, bool:bDistanceAllowed)
{
	if (!iTarget || (iAbilType != ABIL_TARGET_PLAYER && iAbilType != ABIL_TARGET_ENEMY))
		return PLUGIN_CONTINUE

	if (get_entvar(iTarget, var_impulse) == IMPULSE_FAKEPLAYER)
	{
		new iOwner = get_entvar(iTarget, var_fakeowner)
		if (Player[iPlayer][Team] != Player[iOwner][Team])
		{
			kc_player_set_crosshair(iPlayer, bDistanceAllowed ? CROSSHAIR_OK : CROSSHAIR_FAR)
			return PLUGIN_HANDLED
		}
	}

	return PLUGIN_CONTINUE
}

public efk_ability_pre(iPlayer, iTarget)
{
	if (Player[iPlayer][Knife] == g_iKnifeId && Player[iPlayer][Mode] == NINJA_MODE_SHADOW)
		return PLUGIN_CONTINUE

	if (!iTarget)
		return PLUGIN_CONTINUE

	for (new i = 1, Float:fDist; i < MaxClients; i++)
	{
		if (Player[i][FakeSkeleton] == iTarget && Player[iPlayer][Team] != Player[i][Team])
		{
			fDist = rg_entity_range(iPlayer, iTarget)

			if (75.0 > fDist ||  fDist > 700.0)
				return PLUGIN_CONTINUE

			ExecuteHamB(Ham_TakeDamage, iTarget, i, iPlayer, 10.0, DMG_BULLET)

			if (kc_player_get_vision(iPlayer) != VISION_BLIND && !kc_player_in_freeze(iPlayer) && !kc_player_in_chill(iPlayer))
				send_msg_ScreenFade((1<<12), (1<<8), (1<<4), {255, 255, 255}, 100, MSG_ONE, _, iPlayer)

			client_cmd(iPlayer, "spk %s", SOUND_FAILABILITY)

			if (kc_player_get_vision(iPlayer) != VISION_FULL)
				kc_player_set_abil1_charge(iPlayer, -1.0)

			return PLUGIN_HANDLED
		}
	}

	return PLUGIN_CONTINUE
}

public efk_ability2_pre(iPlayer)
{
	if (Player[iPlayer][Knife] != g_iKnifeId || Player[iPlayer][Mode] != NINJA_MODE_SHADOW)
		return PLUGIN_CONTINUE

	if (Player[iPlayer][ShadowUsePressed] || Player[iPlayer][ShadowPendingRift])
		return PLUGIN_HANDLED

	// Reject a missed jump before the core changes the charge.
	if (shadow_has_rifts(iPlayer))
	{
		if (!shadow_can_jump(iPlayer) || get_gametime() < PlayerF[iPlayer][ShadowJumpTime])
			return PLUGIN_HANDLED

		Player[iPlayer][ShadowAimedRift] = shadow_get_jump_target(iPlayer)
		if (!Player[iPlayer][ShadowAimedRift])
			return PLUGIN_HANDLED
	}
	else
		Player[iPlayer][ShadowAimedRift] = 0

	return PLUGIN_CONTINUE
}

public efk_ability2(iPlayer)
{
	if (Player[iPlayer][Mode] != NINJA_MODE_SHADOW)
		return PLUGIN_HANDLED

	Player[iPlayer][ShadowUsePressed] = true
	if (Player[iPlayer][ShadowAimedRift])
		return shadow_jump(iPlayer, Player[iPlayer][ShadowAimedRift])

	return shadow_launch_orb(iPlayer)
}

public efk_ability(iPlayer)
{
	if (Player[iPlayer][Mode] == NINJA_MODE_SHADOW)
		return PLUGIN_HANDLED

	if (Player[iPlayer][Mode] != NINJA_MODE_KAMUI && !pev(iPlayer, pev_maxspeed))
		return PLUGIN_HANDLED

	set_pev(iPlayer, pev_viewmodel, g_pKnifeInvisVStr)

	if (kc_player_get_vision(iPlayer) != VISION_BLIND && !kc_player_in_freeze(iPlayer) && !kc_player_in_chill(iPlayer))
		send_msg_ScreenFade((1<<12), (1<<8), (1<<4), {8, 37, 103}, 130, MSG_ONE, _, iPlayer)

	new Float:fGameTime = get_gametime()

	PlayerF[iPlayer][InvisibleTime] = fGameTime + INVISTIME

	if (Player[iPlayer][Mode] == NINJA_MODE_KAMUI)
	{
		Player[iPlayer][CanSwap] = 0
		PlayerF[iPlayer][FakeRenderDalay] = 0.0

		kc_player_unfreeze(iPlayer)
		kc_player_unchill(iPlayer)
		kc_player_unburn(iPlayer)
		kc_player_invision(iPlayer, INVISTIME, 0, 1)
		kc_player_set_game_flag(iPlayer, PLGF_IN_UNABILITY)
		set_entvar(iPlayer, var_solid, SOLID_NOT)

		engfunc(EngFunc_EmitSound, iPlayer, CHAN_STATIC, SOUND_KAMUI, 1.0, ATTN_NORM, 0, PITCH_NORM)

		checkstuck(iPlayer)

		return PLUGIN_CONTINUE
	}

	PlayerF[iPlayer][FakeRenderDalay] = fGameTime + 0.1

	new plFlags = get_entvar(iPlayer, var_flags)
	if (!(plFlags & FL_ONGROUND) || (plFlags & FL_INWATER))
		return PLUGIN_CONTINUE

	new plBut = get_entvar(iPlayer, var_button)
	if ((plBut & IN_DUCK) && !(plFlags & FL_DUCKING))
		return PLUGIN_CONTINUE

	new iFakeSkeleton = Player[iPlayer][FakeSkeleton]

	if (iFakeSkeleton)
		fakeplayer_think(iFakeSkeleton)

	iFakeSkeleton = rg_create_entity(SZ_INFO_TARGET)
	if (is_nullent(iFakeSkeleton))
	{
		Player[iPlayer][FakeSkeleton] = 0
		return PLUGIN_CONTINUE
	}

	Player[iPlayer][FakeSkeleton] = iFakeSkeleton

	set_fake_params(iPlayer, iFakeSkeleton)
	set_pev(iFakeSkeleton, pev_nextthink, fGameTime + TIME_FAKE)

	PlayerF[iPlayer][FakeSolidDelay] = fGameTime + 0.1

	new iFakeShell = rg_create_entity(SZ_INFO_TARGET)
	Player[iPlayer][FakeShell] = iFakeShell

	set_entvar(iFakeShell, var_movetype, MOVETYPE_FOLLOW)
	set_entvar(iFakeShell, var_aiment, iFakeSkeleton)
	set_entvar(iFakeShell, var_classname, CLASSNAME_FAKEPART)
	set_entvar(iFakeShell, var_impulse, IMPULSE_FAKEPLAYER_SHELL)

	//set_entvar(iFakeShell, var_modelindex, get_entvar(iPlayer, var_modelindex))
	engfunc(EngFunc_SetModel, iFakeShell, fmt("models/player/%s/%s.mdl",
		CUSTOM_PLAYER_MODEL, CUSTOM_PLAYER_MODEL))

	set_entvar(iFakeShell, var_body, get_entvar(iPlayer, var_body))
	set_entvar(iFakeShell, var_skin, get_entvar(iPlayer, var_skin))

	set_entvar(iFakeShell, var_rendermode, kRenderTransAlpha)
	set_entvar(iFakeShell, var_renderamt, 0.1)

	new iFakeKnife = rg_create_entity(SZ_INFO_TARGET)
	Player[iPlayer][FakeKnife] = iFakeKnife

	set_entvar(iFakeKnife, var_movetype, MOVETYPE_FOLLOW)
	set_entvar(iFakeKnife, var_rendermode, kRenderNormal)
	set_entvar(iFakeKnife, var_aiment, iFakeSkeleton)
	set_entvar(iFakeKnife, var_classname, CLASSNAME_FAKEPART)

	set_entvar(iFakeKnife, var_modelindex, g_pKnifePMdl)

	new iHatEnt = kc_player_get_hat_ent(iPlayer)
	if (iHatEnt)
	{
		new iFakeHat = rg_create_entity(SZ_INFO_TARGET)
		Player[iPlayer][FakeHat] = iFakeHat

		set_entvar(iFakeHat, var_movetype, MOVETYPE_FOLLOW)
		set_entvar(iFakeHat, var_rendermode, kRenderNormal)
		set_entvar(iFakeHat, var_aiment, iFakeSkeleton)
		set_entvar(iFakeHat, var_classname, CLASSNAME_FAKEPART)
		set_entvar(iFakeHat, var_modelindex, get_entvar(iHatEnt, var_modelindex))

		new iHatBody = get_entvar(iHatEnt, var_body)

		set_entvar(iFakeHat, var_impulse, IMPULSE_FAKEHAT)
		set_entvar(iFakeHat, var_skin, get_entvar(iHatEnt, var_skin))
		set_entvar(iFakeHat, var_body, iHatBody)

		set_entvar(iFakeHat, var_sequence, iHatBody)
		set_entvar(iFakeHat, var_framerate, 1.0)
		set_entvar(iFakeHat, var_animtime, fGameTime)
	}

	Player[iPlayer][CanSwap] = 1

	return PLUGIN_CONTINUE
}

shadow_launch_orb(iPlayer)
{
	if (Player[iPlayer][Mode] != NINJA_MODE_SHADOW)
		return PLUGIN_HANDLED

	shadow_remove_orbs(iPlayer)
	new iOrb = rg_create_entity(SZ_INFO_TARGET)
	if (is_nullent(iOrb))
		return PLUGIN_HANDLED

	new Float:vOrigin[3], Float:vViewOfs[3], Float:vAngles[3], Float:vDirection[3]
	get_entvar(iPlayer, var_origin, vOrigin)
	get_entvar(iPlayer, var_view_ofs, vViewOfs)
	xs_vec_add(vOrigin, vViewOfs, vOrigin)
	get_entvar(iPlayer, var_v_angle, vAngles)
	angle_vector(vAngles, ANGLEVECTOR_FORWARD, vDirection)

	engfunc(EngFunc_SetModel, iOrb, SPRITE_SHADOW_ORB)
	engfunc(EngFunc_SetOrigin, iOrb, vOrigin)
	set_entvar(iOrb, var_classname, CLASSNAME_SHADOW_ORB)
	set_entvar(iOrb, var_owner, iPlayer)
	set_entvar(iOrb, var_iuser1, get_user_userid(iPlayer))
	set_entvar(iOrb, var_movetype, MOVETYPE_NOCLIP)
	set_entvar(iOrb, var_solid, SOLID_NOT)
	set_entvar(iOrb, var_rendermode, kRenderTransAdd)
	set_entvar(iOrb, var_renderamt, 206.0)
	set_entvar(iOrb, var_scale, SHADOW_ORB_SCALE)
	set_entvar(iOrb, var_frame, 0.0)
	set_entvar(iOrb, var_vuser1, vDirection)
	set_entvar(iOrb, var_vuser2, vOrigin)
	new Float:vVelocity[3]
	xs_vec_mul_scalar(vDirection, SHADOW_ORB_SPEED, vVelocity)
	set_entvar(iOrb, var_velocity, vVelocity)
	set_entvar(iOrb, var_fuser1, SHADOW_ORB_DISTANCE)
	set_entvar(iOrb, var_fuser2, get_gametime())
	set_entvar(iOrb, var_nextthink, get_gametime() + SHADOW_ORB_INTERVAL)
	SetThink(iOrb, "shadow_orb_think")
	shadow_play_view_anim(iPlayer, VIEW_SEQ_RIFT_RELEASE)
	emit_sound(iPlayer, CHAN_WEAPON, SOUND_SHADOW_CAST, 0.65, ATTN_NORM, 0, random_num(97, 103))
	return PLUGIN_CONTINUE
}

public shadow_orb_think(iOrb)
{
	new iOwner = get_entvar(iOrb, var_owner)
	if (!is_user_alive(iOwner) || get_user_userid(iOwner) != get_entvar(iOrb, var_iuser1)
		|| Player[iOwner][Knife] != g_iKnifeId || Player[iOwner][Mode] != NINJA_MODE_SHADOW || get_member_game(m_bRoundTerminating))
	{
		shadow_orb_burst(iOrb, false)
		return
	}

	new Float:fNow = get_gametime()
	new Float:fRemaining = get_entvar(iOrb, var_fuser1)
	new Float:fLastThink = get_entvar(iOrb, var_fuser2)
	new Float:fStep = floatmin(fRemaining, SHADOW_ORB_SPEED * (fNow - fLastThink))
	new Float:vStart[3], Float:vEnd[3], Float:vDirection[3]
	get_entvar(iOrb, var_vuser2, vStart)
	get_entvar(iOrb, var_vuser1, vDirection)
	xs_vec_mul_scalar(vDirection, fStep, vEnd)
	xs_vec_add(vStart, vEnd, vEnd)

	new iTrace = create_tr2()
	engfunc(EngFunc_TraceHull, vStart, vEnd, IGNORE_MONSTERS, HULL_POINT, iOwner, iTrace)
	new Float:fFraction
	get_tr2(iTrace, TR_flFraction, fFraction)
	new bool:bStartSolid = bool:(get_tr2(iTrace, TR_StartSolid) || get_tr2(iTrace, TR_AllSolid))
	if (bStartSolid)
		fFraction = 0.0
	new bool:bHit = fFraction < 1.0 || bStartSolid
	new Float:vHit[3], iTarget
	get_tr2(iTrace, TR_vecEndPos, vHit)
	new Float:vNormal[3]
	if (bHit && !bStartSolid)
		get_tr2(iTrace, TR_vecPlaneNormal, vNormal)
	for (new iPlayer = 1; iPlayer <= MaxClients; iPlayer++)
	{
		if (!is_user_alive(iPlayer) || iPlayer == iOwner
			|| get_member(iPlayer, m_iTeam) == get_member(iOwner, m_iTeam)
			|| kc_player_check_game_flag(iPlayer, PLGF_IN_UNABILITY))
			continue

		new Float:fPlayerFraction
		if (shadow_trace_player(vStart, vEnd, iPlayer, fPlayerFraction)
			&& (fPlayerFraction < fFraction || (!bHit && fPlayerFraction <= fFraction)))
		{
			fFraction = fPlayerFraction
			new Float:vDelta[3]
			xs_vec_sub(vEnd, vStart, vDelta)
			xs_vec_mul_scalar(vDelta, fFraction, vDelta)
			xs_vec_add(vStart, vDelta, vHit)
			iTarget = iPlayer
			bHit = true
		}
	}
	free_tr2(iTrace)

	if (bHit)
	{
		if (!iTarget && !bStartSolid)
		{
			// Keep the billboard on the visible side of the impact plane.
			xs_vec_mul_scalar(vNormal, 3.0, vNormal)
			xs_vec_add(vHit, vNormal, vHit)
		}
		engfunc(EngFunc_SetOrigin, iOrb, vHit)
#if defined kc_player_blocks_projectile
		if (iTarget && kc_player_blocks_projectile(iTarget, iOrb))
			iTarget = 0
#endif
		if (iTarget)
			shadow_spawn_rifts(iOwner, iTarget)
		shadow_orb_burst(iOrb, iTarget != 0)
		return
	}

	fRemaining -= fStep
	if (fRemaining <= 0.0)
	{
		engfunc(EngFunc_SetOrigin, iOrb, vEnd)
		shadow_orb_burst(iOrb, false)
		return
	}

	set_entvar(iOrb, var_vuser2, vEnd)
	set_entvar(iOrb, var_fuser1, fRemaining)
	set_entvar(iOrb, var_fuser2, fNow)
	new Float:fFlightTime = (SHADOW_ORB_DISTANCE - fRemaining) / SHADOW_ORB_SPEED
	set_entvar(iOrb, var_frame, float(floatround(fFlightTime * 36.0, floatround_floor) % SHADOW_ORB_FRAMES))
	set_entvar(iOrb, var_nextthink, fNow + SHADOW_ORB_INTERVAL)
}

bool:shadow_segment_box(const Float:vStart[3], const Float:vEnd[3],
	const Float:vMins[3], const Float:vMaxs[3], &Float:fFraction)
{
	new Float:fEnter = 0.0, Float:fLeave = 1.0
	for (new i; i < 3; i++)
	{
		new Float:fDelta = vEnd[i] - vStart[i]
		if (floatabs(fDelta) < 0.00001)
		{
			if (vStart[i] < vMins[i] || vStart[i] > vMaxs[i])
				return false
			continue
		}

		new Float:fNear = (vMins[i] - vStart[i]) / fDelta
		new Float:fFar = (vMaxs[i] - vStart[i]) / fDelta
		if (fNear > fFar)
		{
			new Float:fSwap = fNear
			fNear = fFar
			fFar = fSwap
		}
		fEnter = floatmax(fEnter, fNear)
		fLeave = floatmin(fLeave, fFar)
		if (fEnter > fLeave)
			return false
	}

	fFraction = fEnter
	return true
}

bool:shadow_trace_player(const Float:vStart[3], const Float:vEnd[3], iPlayer, &Float:fFraction)
{
	new Float:vOrigin[3], Float:vMins[3], Float:vMaxs[3]
	get_entvar(iPlayer, var_origin, vOrigin)
	get_entvar(iPlayer, var_mins, vMins)
	get_entvar(iPlayer, var_maxs, vMaxs)
	xs_vec_add(vOrigin, vMins, vMins)
	xs_vec_add(vOrigin, vMaxs, vMaxs)
	for (new i; i < 3; i++)
	{
		vMins[i] -= SHADOW_ORB_RADIUS
		vMaxs[i] += SHADOW_ORB_RADIUS
	}
	return shadow_segment_box(vStart, vEnd, vMins, vMaxs, fFraction)
}

shadow_orb_burst(iOrb, bool:bEnemy)
{
	new Float:vOrigin[3]
	get_entvar(iOrb, var_origin, vOrigin)
	send_msg_TE_EXPLOSION(vOrigin, g_pShadowImpact, bEnemy ? 5 : 3, 36, SHADOW_BURST_FLAGS, MSG_PVS, vOrigin)
	emit_sound(iOrb, CHAN_BODY, SOUND_SHADOW_IMPACT, bEnemy ? 0.75 : 0.45, ATTN_NORM, 0, bEnemy ? 100 : 115)
	rg_remove_entity(iOrb)
}

shadow_spawn_rifts(iPlayer, iTarget)
{
	if (!shadow_calculate_origins(iPlayer, iTarget))
		return

	new bool:bCreated
	for (new i; i < 3; i++)
	{
		if (g_bShadowRiftPositionValid[iPlayer][i])
		{
			shadow_create_rift(iPlayer, iTarget, g_vShadowRiftOrigins[iPlayer][i], i)
			bCreated = true
		}
	}

	if (bCreated)
		kc_player_set_abil2_charge(iPlayer, 100.0)
}

bool:shadow_has_rifts(iPlayer)
{
	new iRift = NULLENT
	while ((iRift = rg_find_ent_by_class(iRift, CLASSNAME_SHADOW_RIFT)))
	{
		if (get_entvar(iRift, var_owner) == iPlayer && get_entvar(iRift, var_shadow_endtime) > get_gametime())
			return true
	}
	return false
}

bool:shadow_can_jump(iPlayer)
{
	return Player[iPlayer][IsAlive] && Player[iPlayer][Knife] == g_iKnifeId
		&& Player[iPlayer][Mode] == NINJA_MODE_SHADOW
		&& !kc_player_in_silence(iPlayer) && !kc_player_in_freeze(iPlayer)
		&& kc_player_get_capture(iPlayer) == CAPTURE_NONE
		&& !kc_player_check_game_flag(iPlayer, PLGF_IN_UNABILITY)
		&& !get_member_game(m_bRoundTerminating)
}

shadow_get_jump_origin(iPlayer, iRift, Float:vOrigin[3])
{
	new Float:vMins[3]
	get_entvar(iRift, var_origin, vOrigin)
	get_entvar(iPlayer, var_mins, vMins)
	vOrigin[2] -= SHADOW_RIFT_FOOT_OFFSET + vMins[2]
}

shadow_get_jump_target(iPlayer)
{
	new iRift = shadow_get_aimed_rift(iPlayer)
	if (is_nullent(iRift))
		return 0

	new Float:vNewOrigin[3]
	shadow_get_jump_origin(iPlayer, iRift, vNewOrigin)
	new iHull = get_entvar(iPlayer, var_flags) & FL_DUCKING ? HULL_HEAD : HULL_HUMAN
	return shadow_is_hull_vacant(vNewOrigin, iHull, iPlayer) ? iRift : 0
}

shadow_jump(iPlayer, iRift)
{
	new Float:fGameTime = get_gametime()
	if (fGameTime >= PlayerF[iPlayer][ShadowComboEndTime])
		Player[iPlayer][ShadowComboStep] = 0

	Player[iPlayer][ShadowPendingRift] = iRift
	Player[iPlayer][ShadowAttackStarted] = false
	PlayerF[iPlayer][ShadowPendingEndTime] = get_entvar(iRift, var_shadow_endtime)
	PlayerF[iPlayer][ShadowJumpTime] = fGameTime + SHADOW_JUMP_COOLDOWN
	shadow_start_fov(iPlayer, fGameTime)
	shadow_play_view_anim(iPlayer, SHADOW_COMBO[Player[iPlayer][ShadowComboStep]])
	return PLUGIN_CONTINUE
}

shadow_finish_jump(iPlayer)
{
	new iRift = Player[iPlayer][ShadowPendingRift]
	Player[iPlayer][ShadowPendingRift] = 0
	Player[iPlayer][ShadowAimedRift] = 0
	PlayerF[iPlayer][ShadowAimTime] = 0.0
	if (!shadow_can_jump(iPlayer) || is_nullent(iRift)
		|| get_entvar(iRift, var_impulse) != IMPULSE_NINJA_SHADOW
		|| get_entvar(iRift, var_owner) != iPlayer
		|| Float:get_entvar(iRift, var_shadow_endtime) != PlayerF[iPlayer][ShadowPendingEndTime]
		|| Float:get_entvar(iRift, var_shadow_endtime) <= get_gametime())
		return PLUGIN_HANDLED

	new Float:vOldOrigin[3], Float:vNewOrigin[3], Float:vVelocity[3], Float:vBaseVelocity[3], Float:vRiftAngles[3]
	get_entvar(iPlayer, var_origin, vOldOrigin)
	shadow_get_jump_origin(iPlayer, iRift, vNewOrigin)
	get_entvar(iRift, var_angles, vRiftAngles)
	get_entvar(iPlayer, var_velocity, vVelocity)
	get_entvar(iPlayer, var_basevelocity, vBaseVelocity)

	new iHull = get_entvar(iPlayer, var_flags) & FL_DUCKING ? HULL_HEAD : HULL_HUMAN
	if (!shadow_is_hull_vacant(vNewOrigin, iHull, iPlayer))
		return PLUGIN_HANDLED

	new bool:bHit = shadow_damage_segment(iPlayer, vOldOrigin, vNewOrigin)
	engfunc(EngFunc_SetOrigin, iPlayer, vNewOrigin)
	set_entvar(iPlayer, var_origin, vNewOrigin)
	set_entvar(iPlayer, var_angles, vRiftAngles)
	set_entvar(iPlayer, var_v_angle, vRiftAngles)
	set_entvar(iPlayer, var_fixangle, 1)
	set_entvar(iPlayer, var_velocity, vVelocity)
	set_entvar(iPlayer, var_basevelocity, vBaseVelocity)

	send_msg_TE_EXPLOSION(vOldOrigin, g_pShadowShatter, 4, 36, SHADOW_BURST_FLAGS, MSG_PVS, vOldOrigin)
	send_msg_TE_EXPLOSION(vNewOrigin, g_pShadowShatter, 4, 36, SHADOW_BURST_FLAGS, MSG_PVS, vNewOrigin)
	send_msg_TE_EXPLOSION(vOldOrigin, g_pShadowCut, 5, 40, SHADOW_BURST_FLAGS, MSG_PVS, vOldOrigin)
	send_msg_TE_BEAMPOINTS(vOldOrigin, vNewOrigin, g_pShadowBeam, 0, 0, 2, 14, 0,
		{108, 86, 211}, 115, 0, MSG_PVS, vOldOrigin)
	send_msg_TE_BEAMPOINTS(vOldOrigin, vNewOrigin, g_pShadowBeam, 0, 0, 1, 4, 0,
		{205, 231, 255}, 200, 0, MSG_PVS, vOldOrigin)

	engfunc(EngFunc_EmitSound, iPlayer, CHAN_WEAPON,
		bHit ? SOUND_KNIFE_HIT1 : (random(2) ? SOUND_KNIFE_SLASH1 : SOUND_KNIFE_SLASH2),
		1.0, ATTN_NORM, 0, PITCH_NORM)

	shadow_remove_rift(iRift)
	Player[iPlayer][ShadowComboStep] = (Player[iPlayer][ShadowComboStep] + 1) % sizeof SHADOW_COMBO
	PlayerF[iPlayer][ShadowComboEndTime] = get_gametime() + SHADOW_COMBO_WINDOW

	return PLUGIN_CONTINUE
}

shadow_play_jump_attack(iPlayer)
{
	if (!shadow_can_jump(iPlayer))
		return

	new iRift = Player[iPlayer][ShadowPendingRift]
	if (is_nullent(iRift) || get_entvar(iRift, var_impulse) != IMPULSE_NINJA_SHADOW
		|| get_entvar(iRift, var_owner) != iPlayer
		|| Float:get_entvar(iRift, var_shadow_endtime) != PlayerF[iPlayer][ShadowPendingEndTime]
		|| Float:get_entvar(iRift, var_shadow_endtime) <= get_gametime())
		return

	rg_set_animation(iPlayer, PLAYER_ATTACK1)
	new iWeapon = get_member(iPlayer, m_pActiveItem)
	if (is_nullent(iWeapon) || get_member(iWeapon, m_iId) != CSW_KNIFE || pev(iPlayer, pev_viewmodel) != g_pKnifeVStr)
		return

	set_member(iWeapon, m_Weapon_flNextPrimaryAttack,
		floatmax(Float:get_member(iWeapon, m_Weapon_flNextPrimaryAttack), SHADOW_ATTACK_LEAD_TIME))
	set_member(iWeapon, m_Weapon_flNextSecondaryAttack,
		floatmax(Float:get_member(iWeapon, m_Weapon_flNextSecondaryAttack), SHADOW_ATTACK_LEAD_TIME))
}

shadow_play_view_anim(iPlayer, iSeq)
{
	new iWeapon = get_member(iPlayer, m_pActiveItem)
	if (is_nullent(iWeapon) || get_member(iWeapon, m_iId) != CSW_KNIFE || pev(iPlayer, pev_viewmodel) != g_pKnifeVStr)
		return

	kc_player_set_view_anim(iPlayer, iSeq)
	set_member(iWeapon, m_Weapon_flTimeWeaponIdle,
		floatmax(Float:get_member(iWeapon, m_Weapon_flTimeWeaponIdle), SHADOW_VIEW_ANIM_TIME))
}

shadow_start_fov(iPlayer, Float:fGameTime)
{
	new Float:fFov = Float:get_entvar(iPlayer, var_fov)
	if (PlayerF[iPlayer][ShadowFovEndTime] == 0.0)
		PlayerF[iPlayer][ShadowFovBase] = fFov

	PlayerF[iPlayer][ShadowFovFrom] = fFov > 0.0 ? fFov : 90.0
	PlayerF[iPlayer][ShadowFovEndTime] = fGameTime + SHADOW_FOV_EXPAND_TIME + SHADOW_FOV_RETURN_TIME
	PlayerF[iPlayer][ShadowFovUpdateTime] = fGameTime
	Player[iPlayer][ShadowFovClient] = ncl_is_client_api_ready(iPlayer)
	Player[iPlayer][ShadowFovReturning] = false
	if (Player[iPlayer][ShadowFovClient])
	{
		new Float:fBase = PlayerF[iPlayer][ShadowFovBase]
		if (fBase <= 0.0)
			fBase = 90.0
		new Float:fPeak = floatmax(fBase, floatmin(fBase + SHADOW_FOV_BOOST, 120.0))
		ncl_setfov(iPlayer, floatround(fPeak), SHADOW_FOV_EXPAND_TIME)
	}
}

shadow_update_fov(iPlayer, Float:fGameTime)
{
	if (PlayerF[iPlayer][ShadowFovEndTime] == 0.0)
		return

	if (fGameTime >= PlayerF[iPlayer][ShadowFovEndTime])
	{
		shadow_reset_fov(iPlayer)
		return
	}

	if (fGameTime < PlayerF[iPlayer][ShadowFovUpdateTime])
		return

	PlayerF[iPlayer][ShadowFovUpdateTime] = fGameTime + SHADOW_FOV_INTERVAL
	new Float:fBase = PlayerF[iPlayer][ShadowFovBase]
	if (fBase <= 0.0)
		fBase = 90.0

	new Float:fPeak = floatmax(fBase, floatmin(fBase + SHADOW_FOV_BOOST, 120.0))
	new Float:fElapsed = fGameTime - (PlayerF[iPlayer][ShadowFovEndTime]
		- SHADOW_FOV_EXPAND_TIME - SHADOW_FOV_RETURN_TIME)
	if (Player[iPlayer][ShadowPendingRift] && !Player[iPlayer][ShadowAttackStarted]
		&& fElapsed >= SHADOW_FOV_EXPAND_TIME - SHADOW_ATTACK_LEAD_TIME)
	{
		Player[iPlayer][ShadowAttackStarted] = true
		shadow_play_jump_attack(iPlayer)
	}

	new Float:fProgress, Float:fFrom, Float:fTo
	if (fElapsed < SHADOW_FOV_EXPAND_TIME)
	{
		fProgress = floatclamp(fElapsed / SHADOW_FOV_EXPAND_TIME, 0.0, 1.0)
		fFrom = PlayerF[iPlayer][ShadowFovFrom]
		fTo = fPeak
	}
	else
	{
		if (Player[iPlayer][ShadowPendingRift])
		{
			set_entvar(iPlayer, var_fov, fPeak)
			if (!Player[iPlayer][ShadowFovClient])
				send_msg_SetFOV(floatround(fPeak), MSG_ONE, _, iPlayer)
			shadow_finish_jump(iPlayer)
			// The core spent the charge at jump start. Keep E ready until the last rift.
			if (shadow_has_rifts(iPlayer))
				kc_player_set_abil2_charge(iPlayer, 100.0)
			return
		}
		if (Player[iPlayer][ShadowFovClient] && !Player[iPlayer][ShadowFovReturning])
		{
			ncl_setfov(iPlayer, floatround(fBase), floatmax(0.01, PlayerF[iPlayer][ShadowFovEndTime] - fGameTime))
			Player[iPlayer][ShadowFovReturning] = true
		}
		fProgress = floatclamp((fElapsed - SHADOW_FOV_EXPAND_TIME) / SHADOW_FOV_RETURN_TIME, 0.0, 1.0)
		fFrom = fPeak
		fTo = fBase
	}

	fProgress = fProgress * fProgress * (3.0 - 2.0 * fProgress)
	new iFov = floatround(fFrom + (fTo - fFrom) * fProgress)
	if (iFov != floatround(Float:get_entvar(iPlayer, var_fov)))
	{
		set_entvar(iPlayer, var_fov, float(iFov))
		if (!Player[iPlayer][ShadowFovClient])
			send_msg_SetFOV(iFov, MSG_ONE, _, iPlayer)
	}
}

shadow_reset_fov(iPlayer)
{
	Player[iPlayer][ShadowPendingRift] = 0
	if (PlayerF[iPlayer][ShadowFovEndTime] == 0.0)
		return

	set_entvar(iPlayer, var_fov, PlayerF[iPlayer][ShadowFovBase])
	if (Player[iPlayer][ShadowFovClient] && ncl_is_client_api_ready(iPlayer))
		ncl_setfov(iPlayer, PlayerF[iPlayer][ShadowFovBase] > 0.0 ? floatround(PlayerF[iPlayer][ShadowFovBase]) : 90, 0.0)
	else
		send_msg_SetFOV(floatround(PlayerF[iPlayer][ShadowFovBase]), MSG_ONE, _, iPlayer)
	PlayerF[iPlayer][ShadowFovEndTime] = 0.0
}

ninja_update_ability_target(iPlayer)
{
	if (Player[iPlayer][Knife] != g_iKnifeId)
		return

	kc_player_set_abil1_type(iPlayer, ABIL_NORMAL)
	kc_player_set_abil1_dist(iPlayer)
}

bool:shadow_calculate_origins(iPlayer, iTarget)
{
	new Float:vOrigin[3], Float:vOwnerOrigin[3], Float:vLookDirection[3]
	new Float:vAngles[3], Float:vForward[3], Float:vRight[3]
	get_entvar(iTarget, var_origin, vOrigin)
	get_entvar(iPlayer, var_origin, vOwnerOrigin)
	xs_vec_sub(vOrigin, vOwnerOrigin, vLookDirection)
	vLookDirection[2] = 0.0

	if (xs_vec_len(vLookDirection) < 0.001)
	{
		get_entvar(iPlayer, var_v_angle, vAngles)
		vAngles[0] = 0.0
		vAngles[2] = 0.0
	}
	else
	{
		xs_vec_normalize(vLookDirection, vLookDirection)
		vector_to_angle(vLookDirection, vAngles)
		vAngles[0] = 0.0
		vAngles[2] = 0.0
	}

	angle_vector(vAngles, ANGLEVECTOR_FORWARD, vForward)
	angle_vector(vAngles, ANGLEVECTOR_RIGHT, vRight)

	new iValidPositions
	for (new i; i < 3; i++)
	{
		g_bShadowRiftPositionValid[iPlayer][i] = false

		new Float:vDirection[3], Float:vOffset[3]
		switch (i)
		{
			case 0: xs_vec_copy(vForward, vDirection)
			case 1: xs_vec_neg(vRight, vDirection)
			case 2: xs_vec_copy(vRight, vDirection)
		}

		xs_vec_mul_scalar(vDirection, SHADOW_RIFT_DISTANCE, vOffset)
		xs_vec_add(vOrigin, vOffset, g_vShadowRiftOrigins[iPlayer][i])

		new Float:vStart[3], Float:vEnd[3], Float:fFraction
		xs_vec_copy(g_vShadowRiftOrigins[iPlayer][i], vStart)
		xs_vec_copy(vStart, vEnd)
		vStart[2] += 48.0
		vEnd[2] -= 96.0

		new iTrace = create_tr2()
		engfunc(EngFunc_TraceLine, vStart, vEnd, IGNORE_MONSTERS, iTarget, iTrace)
		get_tr2(iTrace, TR_flFraction, fFraction)
		if (fFraction >= 1.0)
		{
			free_tr2(iTrace)
			continue
		}

		get_tr2(iTrace, TR_vecEndPos, g_vShadowRiftOrigins[iPlayer][i])
		free_tr2(iTrace)

		new Float:fFloorDelta = floatabs(g_vShadowRiftOrigins[iPlayer][i][2] - vOrigin[2])
		if (fFloorDelta > 64.0)
			continue

		g_vShadowRiftOrigins[iPlayer][i][2] += SHADOW_RIFT_FOOT_OFFSET + 1.0
		if (!shadow_is_hull_vacant(g_vShadowRiftOrigins[iPlayer][i], HULL_HUMAN, iPlayer))
			continue

		g_bShadowRiftPositionValid[iPlayer][i] = true
		iValidPositions++
	}

	return iValidPositions > 0
}

shadow_create_rift(iOwner, iTarget, const Float:vOrigin[3], iSlot)
{
	new iRift = rg_create_entity(SZ_INFO_TARGET)
	if (is_nullent(iRift))
		return NULLENT

	new Float:vAngles[3], Float:vTargetOrigin[3], Float:vStartOrigin[3]
	new Float:fGameTime = get_gametime()
	new Float:vTargetMins[3], Float:vLookDirection[3]
	get_entvar(iTarget, var_origin, vTargetOrigin)
	get_entvar(iTarget, var_origin, vStartOrigin)
	get_entvar(iTarget, var_mins, vTargetMins)
	vStartOrigin[2] += vTargetMins[2] + SHADOW_RIFT_FOOT_OFFSET + 1.0
	new Float:vTraceEnd[3]
	xs_vec_copy(vOrigin, vTraceEnd)
	if (is_wall_between(vStartOrigin, vTraceEnd, iOwner))
	{
		rg_remove_entity(iRift)
		return NULLENT
	}
	xs_vec_sub(vTargetOrigin, vOrigin, vLookDirection)
	vector_to_angle(vLookDirection, vAngles)
	vAngles[2] = 0.0

	engfunc(EngFunc_SetModel, iRift, SPRITE_SHADOW_RIFT)
	engfunc(EngFunc_SetOrigin, iRift, vOrigin)
	engfunc(EngFunc_SetSize, iRift, Float:{-16.0, -16.0, -36.0}, Float:{16.0, 16.0, 36.0})

	set_entvar(iRift, var_classname, CLASSNAME_SHADOW_RIFT)
	set_entvar(iRift, var_impulse, IMPULSE_NINJA_SHADOW)
	set_entvar(iRift, var_owner, iOwner)
	set_entvar(iRift, var_team, get_member(iOwner, m_iTeam))
	set_entvar(iRift, var_origin, vOrigin)
	set_entvar(iRift, var_angles, vAngles)
	new iPhase = iSlot * SHADOW_RIFT_FRAMES / 3
	set_entvar(iRift, var_shadow_phase, iPhase)
	set_entvar(iRift, var_frame, float(iPhase))
	set_entvar(iRift, var_rendercolor, Float:{255.0, 255.0, 255.0})
	set_entvar(iRift, var_shadow_startorigin, vOrigin)
	set_entvar(iRift, var_shadow_endorigin, vOrigin)
	set_entvar(iRift, var_shadow_spread_starttime, fGameTime)
	set_entvar(iRift, var_shadow_spread_endtime, 0.0)
	set_entvar(iRift, var_movetype, MOVETYPE_NONE)
	set_entvar(iRift, var_solid, SOLID_NOT)
	set_entvar(iRift, var_takedamage, DAMAGE_NO)
	set_entvar(iRift, var_shadow_hulltime, fGameTime + SHADOW_RIFT_SPREAD_TIME)
	set_entvar(iRift, var_shadow_endtime, fGameTime + SHADOW_RIFT_LIFE)
	PlayerF[iOwner][ShadowLastExpiry] = fGameTime + SHADOW_RIFT_LIFE
	set_entvar(iRift, var_nextthink, fGameTime + SHADOW_RIFT_THINK_INTERVAL)

	shadow_set_rift_scale(iRift, 1.0)
	SetThink(iRift, "shadow_rift_think")
	return iRift
}



shadow_set_rift_scale(iRift, Float:fProgress)
{
	new Float:fEase = fProgress * fProgress * (3.0 - 2.0 * fProgress)
	set_entvar(iRift, var_scale, SHADOW_RIFT_SCALE * (0.25 + 0.75 * fEase))
	set_entvar(iRift, var_rendermode, fProgress >= 1.0 ? kRenderNormal : kRenderTransTexture)
	set_entvar(iRift, var_renderamt, 255.0 * fEase)
}

public shadow_rift_think(iRift)
{
	new Float:fGameTime = get_gametime()
	new Float:fEndTime = get_entvar(iRift, var_shadow_endtime)
	if (fGameTime >= fEndTime)
	{
		shadow_remove_rift(iRift)
		return
	}

	new Float:fAge = fGameTime - Float:get_entvar(iRift, var_shadow_spread_starttime)
	new iFrame = floatround(fAge * SHADOW_RIFT_FPS, floatround_floor) + get_entvar(iRift, var_shadow_phase)
	set_entvar(iRift, var_frame, float(iFrame % SHADOW_RIFT_FRAMES))

	new Float:fSpreadEndTime = get_entvar(iRift, var_shadow_spread_endtime)
	if (fGameTime < fSpreadEndTime)
	{
		shadow_set_rift_scale(iRift, 1.0 - (fSpreadEndTime - fGameTime) / SHADOW_RIFT_SPREAD_TIME)
		set_entvar(iRift, var_nextthink, fGameTime + SHADOW_RIFT_THINK_INTERVAL)
		return
	}

	if (fGameTime >= Float:get_entvar(iRift, var_shadow_hulltime))
	{
		new Float:vEndOrigin[3]
		get_entvar(iRift, var_shadow_endorigin, vEndOrigin)
		if (!shadow_is_world_hull_vacant(vEndOrigin, HULL_HUMAN, iRift))
		{
			shadow_remove_rift(iRift)
			return
		}
		set_entvar(iRift, var_shadow_hulltime, fGameTime + 0.1)

		if (fSpreadEndTime > 0.0)
		{
			set_entvar(iRift, var_velocity, NULL_VECTOR)
			set_entvar(iRift, var_movetype, MOVETYPE_NONE)
			engfunc(EngFunc_SetOrigin, iRift, vEndOrigin)
			set_entvar(iRift, var_shadow_spread_endtime, 0.0)
			shadow_set_rift_scale(iRift, 1.0)
		}
	}

	new Float:fRemaining = fEndTime - fGameTime
	if (fRemaining <= SHADOW_FADE_TIME)
		shadow_set_rift_scale(iRift, fRemaining / SHADOW_FADE_TIME)

	set_entvar(iRift, var_nextthink, fGameTime + SHADOW_RIFT_THINK_INTERVAL)
}

shadow_remove_rift(iRift)
{
	if (is_nullent(iRift) || get_entvar(iRift, var_impulse) != IMPULSE_NINJA_SHADOW)
		return

	new iOwner = get_entvar(iRift, var_owner)
	if (1 <= iOwner <= MaxClients && Player[iOwner][ShadowAimedRift] == iRift)
		Player[iOwner][ShadowAimedRift] = 0

	// The engine can still find the removed entity until the end of this frame.
	set_entvar(iRift, var_shadow_endtime, 0.0)
	rg_remove_entity(iRift)
}

shadow_remove_owned(iOwner)
{
	shadow_remove_orbs(iOwner)
	Player[iOwner][ShadowAimedRift] = 0
	PlayerF[iOwner][ShadowComboEndTime] = 0.0
	PlayerF[iOwner][ShadowLastExpiry] = 0.0
	PlayerF[iOwner][ShadowAimTime] = 0.0
	new iRift = NULLENT
	while ((iRift = rg_find_ent_by_class(iRift, CLASSNAME_SHADOW_RIFT)))
		if (get_entvar(iRift, var_owner) == iOwner)
			shadow_remove_rift(iRift)
}

shadow_remove_orbs(iOwner)
{
	new iOrb = NULLENT
	while ((iOrb = rg_find_ent_by_class(iOrb, CLASSNAME_SHADOW_ORB)))
	{
		if (get_entvar(iOrb, var_owner) == iOwner)
			rg_remove_entity(iOrb)
	}
}

public RG_CSGameRules_CleanUpMap_Post()
{
	new iOrb = NULLENT
	while ((iOrb = rg_find_ent_by_class(iOrb, CLASSNAME_SHADOW_ORB)))
		rg_remove_entity(iOrb)

	new iRift = NULLENT
	while ((iRift = rg_find_ent_by_class(iRift, CLASSNAME_SHADOW_RIFT)))
		shadow_remove_rift(iRift)
}

bool:shadow_is_hull_vacant(const Float:vOrigin[3], iHull, iIgnore)
{
	new iTrace = create_tr2()
	engfunc(EngFunc_TraceHull, vOrigin, vOrigin, DONT_IGNORE_MONSTERS, iHull, iIgnore, iTrace)
	new bool:bVacant = !get_tr2(iTrace, TR_StartSolid) && !get_tr2(iTrace, TR_AllSolid) && get_tr2(iTrace, TR_InOpen)
	free_tr2(iTrace)
	return bVacant
}

bool:shadow_is_world_hull_vacant(const Float:vOrigin[3], iHull, iIgnore)
{
	new iTrace = create_tr2()
	engfunc(EngFunc_TraceHull, vOrigin, vOrigin, IGNORE_MONSTERS, iHull, iIgnore, iTrace)
	new bool:bVacant = !get_tr2(iTrace, TR_StartSolid) && !get_tr2(iTrace, TR_AllSolid) && get_tr2(iTrace, TR_InOpen)
	free_tr2(iTrace)
	return bVacant
}

shadow_get_aimed_rift(iPlayer)
{
	new Float:vStart[3], Float:vAngles[3], Float:vForward[3], Float:vViewOfs[3]
	get_entvar(iPlayer, var_origin, vStart)
	get_entvar(iPlayer, var_view_ofs, vViewOfs)
	xs_vec_add(vStart, vViewOfs, vStart)
	get_entvar(iPlayer, var_v_angle, vAngles)
	angle_vector(vAngles, ANGLEVECTOR_FORWARD, vForward)

	new iBestRift = NULLENT
	new Float:fBestDistance = SHADOW_RIFT_RANGE + 1.0
	new Float:fBestAimScore = 99999.0
	new Float:fNow = get_gametime()
	new iRift = NULLENT
	while ((iRift = rg_find_ent_by_class(iRift, CLASSNAME_SHADOW_RIFT)))
	{
		if (get_entvar(iRift, var_owner) != iPlayer || get_entvar(iRift, var_shadow_endtime) <= fNow
			|| get_entvar(iRift, var_shadow_spread_endtime) > fNow)
			continue

		new Float:vRiftOrigin[3], Float:vAimOrigin[3], Float:vOffset[3], Float:vClosest[3]
		get_entvar(iRift, var_origin, vRiftOrigin)
		xs_vec_copy(vRiftOrigin, vAimOrigin)
		vAimOrigin[2] += 12.0
		xs_vec_sub(vAimOrigin, vStart, vOffset)
		new Float:fAlong = xs_vec_dot(vOffset, vForward)
		if (fAlong <= 0.0 || fAlong > SHADOW_RIFT_RANGE)
			continue

		xs_vec_mul_scalar(vForward, fAlong, vClosest)
		xs_vec_add(vStart, vClosest, vClosest)
		new Float:fAimOffset = get_distance_f(vAimOrigin, vClosest)
		if (fAimOffset > SHADOW_AIM_RADIUS)
			continue

		new Float:fAimScore = fAimOffset / fAlong
		if (fAimScore > fBestAimScore + 0.0001
			|| (floatabs(fAimScore - fBestAimScore) <= 0.0001 && fAlong >= fBestDistance))
			continue

		new iTrace = create_tr2()
		new Float:fFraction
		engfunc(EngFunc_TraceLine, vStart, vAimOrigin, IGNORE_MONSTERS, iPlayer, iTrace)
		get_tr2(iTrace, TR_flFraction, fFraction)
		free_tr2(iTrace)
		if (fFraction < 0.98)
			continue

		fBestAimScore = fAimScore
		fBestDistance = fAlong
		iBestRift = iRift
	}

	return iBestRift
}

bool:shadow_damage_segment(iPlayer, const Float:vStart[3], const Float:vEnd[3])
{
	new Float:vSegment[3]
	xs_vec_sub(vEnd, vStart, vSegment)
	new Float:fLengthSq = xs_vec_dot(vSegment, vSegment)
	if (fLengthSq <= 0.0)
		return false

	new bool:bHit = false

	for (new iTarget = 1; iTarget <= MaxClients; iTarget++)
	{
		if (iTarget == iPlayer || !is_user_alive(iTarget))
			continue

		new Float:vOrigin[3], Float:vMins[3], Float:vMaxs[3], Float:vOffset[3], Float:vClosest[3]
		get_entvar(iTarget, var_origin, vOrigin)
		get_entvar(iTarget, var_mins, vMins)
		get_entvar(iTarget, var_maxs, vMaxs)
		vOrigin[2] += (vMins[2] + vMaxs[2]) * 0.5
		xs_vec_sub(vOrigin, vStart, vOffset)
		new Float:fAlong = floatclamp(xs_vec_dot(vOffset, vSegment) / fLengthSq, 0.0, 1.0)
		xs_vec_mul_scalar(vSegment, fAlong, vClosest)
		xs_vec_add(vStart, vClosest, vClosest)
		if (get_distance_f(vOrigin, vClosest) > 48.0)
			continue

		new iTrace = create_tr2()
		engfunc(EngFunc_TraceLine, vClosest, vOrigin, IGNORE_MONSTERS, iPlayer, iTrace)
		new Float:fFraction
		get_tr2(iTrace, TR_flFraction, fFraction)
		new bool:bBlocked = get_tr2(iTrace, TR_StartSolid) || get_tr2(iTrace, TR_AllSolid)
			|| fFraction < 1.0
		free_tr2(iTrace)
		if (bBlocked)
			continue

		get_entvar(iTarget, var_origin, vOrigin)
		send_msg_TE_EXPLOSION(vOrigin, g_pShadowCut, 4, 40, SHADOW_BURST_FLAGS, MSG_PVS, vOrigin)
		set_member(iTarget, m_LastHitGroup, HIT_GENERIC)
		new iDamageAttacker = get_member(iTarget, m_iTeam) == get_member(iPlayer, m_iTeam) ? 0 : iPlayer
		ExecuteHamB(Ham_TakeDamage, iTarget, iPlayer, iDamageAttacker, 5.0, DMG_GENERIC)
		bHit = true

		if (!is_user_alive(iTarget))
			continue

		kc_player_slow(iTarget, 0.1, 0.5)
	}

	return bHit
}

set_fake_params(iOwner, iFakeSkeleton)
{
	engfunc(EngFunc_SetModel, iFakeSkeleton, MODEL_PLAYER_ANIMATIONS)

	new blend[2], seq, iPlayerSeq, Float:vAngles[3]
	pev(iOwner, pev_blending, blend)
	iPlayerSeq = get_entvar(iOwner, var_gaitsequence)

	new Float:fFrameRate = (iPlayerSeq == 3 ? 2.0 : 1.0)

	set_entvar(iFakeSkeleton, var_classname, CLASSNAME_FAKEPLAYER)
	set_entvar(iFakeSkeleton, var_impulse, IMPULSE_FAKEPLAYER)
	set_entvar(iFakeSkeleton, var_team, Player[iOwner][Team])
	set_entvar(iFakeSkeleton, var_framerate, fFrameRate)
	set_entvar(iFakeSkeleton, var_gravity, 0.000001)
	set_entvar(iFakeSkeleton, var_movetype, MOVETYPE_PUSHSTEP)
	set_entvar(iFakeSkeleton, var_solid, SOLID_TRIGGER)
	set_entvar(iFakeSkeleton, var_rendermode, kRenderTransAlpha)
	set_entvar(iFakeSkeleton, var_renderamt, 0.0)
	set_entvar(iFakeSkeleton, var_takedamage, 1.0)
	set_entvar(iFakeSkeleton, var_health, 1.0)
	set_entvar(iFakeSkeleton, var_fakeowner, iOwner)

	switch (iPlayerSeq)
	{
		case 1: seq = 0 // idle
		case 2: seq = 2 // crouch_idle
		case 3: seq = 4 // walk
		case 4: seq = 6 // run
		case 5: seq = 8 // crouch_run
	}

	if(blend[0] <= 128)
	{
		blend[0] = min(blend[0], 127)
		set_pev(iFakeSkeleton, pev_blending_0, blend[0] * 2)
	}
	else
	{
		set_pev(iFakeSkeleton, pev_blending_0, (blend[0] - 128) * 2)
		seq++
	}

	if (iPlayerSeq == 2 || iPlayerSeq == 5)
		engfunc(EngFunc_SetSize, iFakeSkeleton, {-16.0, -16.0, -18.0 }, { 16.0,  16.0,  32.0 })
	else
		engfunc(EngFunc_SetSize, iFakeSkeleton, {-16.0, -16.0, -36.0 }, { 16.0,  16.0,  36.0 })

	vAngles[0] = 0.0
	vAngles[1] = get_member(iOwner, m_flGaityaw)
	vAngles[2] = 0.0

	new main_seq = get_entvar(iOwner, var_sequence)
	if(main_seq  == 74 || main_seq  == 76)
	{
		new Float:fGameTime = get_gametime()

		set_entvar(iFakeSkeleton, var_sequence, seq + 10)
		set_entvar(iFakeSkeleton, var_frame, 0.0)
		set_entvar(iFakeSkeleton, var_animtime, fGameTime)
		PlayerF[iOwner][FakeAttackDalay] = fGameTime + 1.366666 / fFrameRate
	}
	else
	{
		set_entvar(iFakeSkeleton, var_sequence, seq)
		set_entvar(iFakeSkeleton, var_frame, Float:get_member(iOwner, m_flGaitframe))
	}

	set_entvar(iFakeSkeleton, var_angles, vAngles)

	new Float:vOrigin[3]
	get_entvar(iOwner, var_origin, vOrigin)
	get_entvar(iOwner, var_velocity, PlayerF[iOwner][FakeVelocity])

	engfunc(EngFunc_SetOrigin, iFakeSkeleton, vOrigin)
	set_entvar(iFakeSkeleton, var_origin, vOrigin)

	Player[iOwner][FakeMode] = MODE_LASTMOVE
	Player[iOwner][FakeSeq] = iPlayerSeq

	static fakeSoldReg
	if (!fakeSoldReg)
	{
		RegisterHamFromEntity(Ham_TakeDamage, iFakeSkeleton, "fw_FakeDamage")
		fakeSoldReg = true
	}

	SetThink(iFakeSkeleton, "fakeplayer_think")
	SetTouch(iFakeSkeleton, "fakeplayer_touch")
}

new const Float:fUnstuckSize[][3] = {
	{0.0, 0.0, 2.0}, {0.0, 0.0, -2.0}, {0.0, 2.0, 0.0}, {0.0, -2.0, 0.0}, {2.0, 0.0, 0.0}, {-2.0, 0.0, 0.0}, {-2.0, 2.0, 2.0}, {2.0, 2.0, 2.0}, {2.0, -2.0, 2.0}, {2.0, 2.0, -2.0}, {-2.0, -2.0, 2.0}, {2.0, -2.0, -2.0}, {-2.0, 2.0, -2.0}, {-2.0, -2.0, -2.0},
	{0.0, 0.0, 4.0}, {0.0, 0.0, -4.0}, {0.0, 4.0, 0.0}, {0.0, -4.0, 0.0}, {4.0, 0.0, 0.0}, {-4.0, 0.0, 0.0}, {-4.0, 4.0, 4.0}, {4.0, 4.0, 4.0}, {4.0, -4.0, 4.0}, {4.0, 4.0, -4.0}, {-4.0, -4.0, 4.0}, {4.0, -4.0, -4.0}, {-4.0, 4.0, -4.0}, {-4.0, -4.0, -4.0},
	{0.0, 0.0, 6.0}, {0.0, 0.0, -6.0}, {0.0, 6.0, 0.0}, {0.0, -6.0, 0.0}, {6.0, 0.0, 0.0}, {-6.0, 0.0, 0.0}, {-6.0, 6.0, 6.0}, {6.0, 6.0, 6.0}, {6.0, -6.0, 6.0}, {6.0, 6.0, -6.0}, {-6.0, -6.0, 6.0}, {6.0, -6.0, -6.0}, {-6.0, 6.0, -6.0}, {-6.0, -6.0, -6.0},
	{0.0, 0.0, 8.0}, {0.0, 0.0, -8.0}, {0.0, 8.0, 0.0}, {0.0, -8.0, 0.0}, {8.0, 0.0, 0.0}, {-8.0, 0.0, 0.0}, {-8.0, 8.0, 8.0}, {8.0, 8.0, 8.0}, {8.0, -8.0, 8.0}, {8.0, 8.0, -8.0}, {-8.0, -8.0, 8.0}, {8.0, -8.0, -8.0}, {-8.0, 8.0, -8.0}, {-8.0, -8.0, -8.0},
	{0.0, 0.0, 10.0}, {0.0, 0.0, -10.0}, {0.0, 10.0, 0.0}, {0.0, -10.0, 0.0}, {10.0, 0.0, 0.0}, {-10.0, 0.0, 0.0}, {-10.0, 10.0, 10.0}, {10.0, 10.0, 10.0}, {10.0, -10.0, 10.0}, {10.0, 10.0, -10.0}, {-10.0, -10.0, 10.0}, {10.0, -10.0, -10.0}, {-10.0, 10.0, -10.0}, {-10.0, -10.0, -10.0}
}

checkstuck(const iPlayer)
{
	new Float:vOrigin[3], Float:vMins[3], Float:vVec[3]

	get_entvar(iPlayer, var_origin, vOrigin)
	new iHull = get_entvar(iPlayer, var_flags) & FL_DUCKING ? HULL_HEAD : HULL_HUMAN
	if (!is_hull_vacant(vOrigin, iHull, iPlayer) && get_entvar(iPlayer, var_movetype) != MOVETYPE_NOCLIP && get_entvar(iPlayer, var_solid) != SOLID_NOT)
	{
		get_entvar(iPlayer, var_mins, vMins)
		vVec[2] = vOrigin[2]
		for (new i; i < sizeof fUnstuckSize; ++i)
		{
			vVec[0] = vOrigin[0] - vMins[0] * fUnstuckSize[i][0]
			vVec[1] = vOrigin[1] - vMins[1] * fUnstuckSize[i][1]
			vVec[2] = vOrigin[2] - vMins[2] * fUnstuckSize[i][2]
			if (is_hull_vacant(vVec, iHull, iPlayer))
			{
				set_entvar(iPlayer, var_origin, vVec)
				break
			}
		}
	}
}

bool:is_hull_vacant(Float:vOrigin[3], iHull, iEnt)
{
	engfunc(EngFunc_TraceHull, vOrigin, vOrigin, DONT_IGNORE_MONSTERS, iHull, iEnt, 0)
	return !get_tr2(0, TR_StartSolid) || !get_tr2(0, TR_AllSolid)
}

Float:rg_entity_range(iEntA, iEntB)
{
	static Float:vOriginA[3], Float:vOriginB[3]
	get_entvar(iEntA, var_origin, vOriginA)
	get_entvar(iEntB, var_origin, vOriginB)

	return get_distance_f(vOriginA, vOriginB)
}

rg_find_ent_by_aiment(iEnt, const szClassName[], iAimEnt)
{
	while ((iEnt = rg_find_ent_by_class(iEnt, szClassName)) && get_entvar(iEnt, var_aiment) != iAimEnt) {}
	return iEnt
}

check_stab_hit(iPlayer)
{
	new tr = create_tr2()
	new Float:vSrc[3], Float:vEnd[3], Float:vAdd[3]

	get_entvar(iPlayer, var_origin, vSrc)
	get_entvar(iPlayer, var_view_ofs, vEnd)
	xs_vec_add(vSrc, vEnd, vSrc)

	get_entvar(iPlayer, var_v_angle, vAdd)
	engfunc(EngFunc_MakeVectors, vAdd)
	global_get(glb_v_forward, vAdd)
	xs_vec_mul_scalar(vAdd, 32.0, vAdd)
	xs_vec_add(vSrc, vAdd, vEnd)

	new Float:fFraction
	engfunc(EngFunc_TraceLine, vSrc, vEnd, DONT_IGNORE_MONSTERS, iPlayer, tr)
	get_tr2(tr, TR_flFraction, fFraction)

	if (fFraction >= 1.0)
	{
		engfunc(EngFunc_TraceHull, vSrc, vEnd, DONT_IGNORE_MONSTERS, HULL_HEAD, iPlayer, tr)
		get_tr2(tr, TR_flFraction, fFraction)
	}

	free_tr2(tr)
	return fFraction < 1.0
}
