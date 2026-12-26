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

new const MODEL_V_KNIFE[] = "models/next21_efk/v_ninja_rift_v18.mdl"
new const MODEL_V_KNIFE_I[] = "models/next21_efk/v_ninja_knife_i_b02.mdl"
new const MODEL_MIMIC[] = "models/next21_efk/ninja_mimic_v1.mdl"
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

#define KNIFE_SLASH_CROUCH	11
#define KNIFE_SLASH			13
#define FAKE_ATTACK_RATE	192.0	// 256 * 30 fps / 40 intervals

// Indexed by PLAYER_SEQ_* from efk_player_b7.mdl.
new const Float:FAKE_FRAMES[] = {0.0, 60.0, 30.0, 32.0, 36.0, 30.0, 60.0, 60.0, 50.0, 60.0}
new const Float:FAKE_FPS[] = {0.0, 15.0, 10.0, 30.0, 60.0, 30.0, 30.0, 30.0, 30.0, 24.0}
new const Float:FAKE_STRIDE[] = {0.0, 0.0, 0.0, 58.36, 138.16, 67.97, 0.0, 0.0, 0.0, 0.0}
new bool:g_bMimicModel, g_pGravity, g_pStepSize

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

#define var_fake_expiry				var_fuser1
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
	FakeGait,
	FakeLastGait,
	FakeButtons,
	FakeYaw,
	FakePitch,
	bool:FakeDucked,
	bool:FakeBackward,
	bool:FakeSlashDucked,
	FakeMode,
	FakeSkeleton,
	FakeShell,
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
	Float:FakeView[3],
	Float:FakeLastOrigin[3],
	Float:FakeLastTime,
	Float:FakeFrame,
	Float:FakeSolidDelay,
	Float:FakeRenderDelay,
	Float:FakeAttackEnd,
	Float:FakeStepDistance,
	Float:FakeStepCheck,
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
	g_bMimicModel = file_exists(MODEL_MIMIC) != 0
	if (g_bMimicModel)
		precache_model(MODEL_MIMIC)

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
	g_pGravity = get_cvar_pointer("sv_gravity")
	g_pStepSize = get_cvar_pointer("sv_stepsize")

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
	Player[iPlayer][Knife] = 0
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

	fake_remove(iPlayer)
}

public fw_PlayerSpawn(iPlayer)
{
	if (is_user_alive(iPlayer))
	{
		shadow_reset_fov(iPlayer)
		Player[iPlayer][IsAlive] = true
		PlayerF[iPlayer][FakeRenderDelay] = 0.0
		PlayerF[iPlayer][InvisibleTime] = 0.0
		PlayerF[iPlayer][ShadowJumpTime] = 0.0
		Player[iPlayer][ShadowUsePressed] = false
		shadow_remove_owned(iPlayer)

		if (Player[iPlayer][Knife] == g_iKnifeId)
			ninja_update_ability_target(iPlayer)

		fake_remove(iPlayer)
	}
}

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

	if (PlayerF[iPlayer][FakeRenderDelay] > 0.0 && PlayerF[iPlayer][FakeRenderDelay] <= fGameTime)
	{
		if (Player[iPlayer][FakeShell] && !is_nullent(Player[iPlayer][FakeShell]))
		{
			set_entvar(Player[iPlayer][FakeShell], var_renderamt, 16.0)
			set_entvar(Player[iPlayer][FakeShell], var_rendermode, kRenderNormal)
		}
		PlayerF[iPlayer][FakeRenderDelay] = 0.0

		if (pev(iPlayer, pev_viewmodel) != g_pKnifeInvisVStr)
		{
			PlayerF[iPlayer][InvisibleTime] = 0.0
			engfunc(EngFunc_EmitSound, iPlayer, CHAN_STATIC, SOUND_UNINVIS, 1.0, ATTN_NORM, 0, PITCH_NORM)
		}
		else
			kc_player_invision(iPlayer, INVISTIME, Player[iPlayer][FakeSkeleton], 0)
	}

	new iFake = Player[iPlayer][FakeSkeleton]
	if (!iFake)
		return HAM_IGNORED

	new iButtons = get_entvar(iPlayer, var_button)
	new iPressed = iButtons & ~Player[iPlayer][FakeButtons]
	Player[iPlayer][FakeButtons] = iButtons
	if (!(iPressed & (IN_USE | IN_RELOAD)) || kc_player_in_silence(iPlayer))
		return HAM_IGNORED

	new bool:bSwapped = fGameTime < kc_player_get_swap(iPlayer)
	if (iPressed & (bSwapped ? IN_RELOAD : IN_USE))
	{
		if (Player[iPlayer][FakeMode] == MODE_FOLLOW)
		{
			fake_capture(iPlayer, iFake, fGameTime)
			Player[iPlayer][FakeMode] = MODE_LASTMOVE
		}
		else
			Player[iPlayer][FakeMode] = MODE_FOLLOW
	}

	if ((iPressed & (bSwapped ? IN_USE : IN_RELOAD)) && Player[iPlayer][CanSwap]
		&& !PlayerF[iPlayer][InvisibleTime] && kc_player_get_capture(iPlayer) == CAPTURE_NONE)
		fake_swap(iPlayer, iFake, fGameTime)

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
	PlayerF[iVictim][FakeRenderDelay] = 0.0
	shadow_remove_owned(iVictim)

	fake_remove(iVictim)
}

public efk_player_change_team(iPlayer, iTeam)
{
	if (Player[iPlayer][Team] != iTeam)
		fake_remove(iPlayer)

	Player[iPlayer][Team] = iTeam
	Player[iPlayer][ShadowPendingRift] = 0
	shadow_remove_owned(iPlayer)
}

public fw_FakeDamage(iEnt, iInflictor, iAttacker)
{
	if (GetHamReturnStatus() == HAM_SUPERCEDE || is_nullent(iEnt) || get_entvar(iEnt, var_impulse) != IMPULSE_FAKEPLAYER)
		return HAM_IGNORED

	new iOwner = get_entvar(iEnt, var_fakeowner)
	if (!(1 <= iOwner <= MaxClients) || Player[iOwner][FakeSkeleton] != iEnt)
		return HAM_IGNORED

	if (is_entity_player(iAttacker))
	{
		if (iAttacker != iOwner && Player[iAttacker][Team] == Player[iOwner][Team])
			return HAM_SUPERCEDE

		if (iAttacker == iInflictor && Player[iAttacker][Team] != Player[iOwner][Team]
			&& kc_player_get_vision(iAttacker) != VISION_BLIND && !kc_player_in_freeze(iAttacker) && !kc_player_in_chill(iAttacker))
			send_msg_ScreenFade((1<<12), (1<<8), (1<<4), {255, 255, 255}, 100, MSG_ONE, _, iAttacker)
	}

	fake_remove(iOwner)
	SetHamReturnInteger(1)
	return HAM_SUPERCEDE
}

fake_remove(iOwner)
{
	new iEnt = Player[iOwner][FakeSkeleton]
	if (!iEnt)
		return

	Player[iOwner][FakeSkeleton] = 0
	Player[iOwner][FakeShell] = 0
	Player[iOwner][CanSwap] = 0
	kc_invision_unfake(iOwner)

	if (is_nullent(iEnt) || get_entvar(iEnt, var_impulse) != IMPULSE_FAKEPLAYER || get_entvar(iEnt, var_fakeowner) != iOwner)
		return

	new iPart = NULLENT
	while ((iPart = rg_find_ent_by_aiment(iPart, CLASSNAME_FAKEPART, iEnt)))
		rg_remove_entity(iPart)

	new Float:vOrigin[3]
	get_entvar(iEnt, var_origin, vOrigin)
	send_msg_TE_SPRITE(vOrigin, sprIllusion, 8, 100)
	set_entvar(iEnt, var_takedamage, DAMAGE_NO)
	set_entvar(iEnt, var_solid, SOLID_NOT)
	rg_remove_entity(iEnt)
}

public fakeplayer_touch(iEnt, iOther)
{
	if (iOther > MaxClients && get_entvar(iOther, var_impulse) == IMPULSE_FIELD_WALL)
	{
		new iOwner = get_entvar(iEnt, var_fakeowner), iFieldOwner = get_entvar(iOther, var_owner)
		if (1 <= iFieldOwner <= MaxClients && Player[iOwner][FakeSkeleton] == iEnt && Player[iFieldOwner][Team] != Player[iOwner][Team])
			fake_remove(iOwner)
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
	PlayerF[iPlayer][FakeRenderDelay] = 0.0
	shadow_reset_fov(iPlayer)
	shadow_remove_orbs(iPlayer)
	PlayerF[iPlayer][ShadowComboEndTime] = 0.0
	if (PlayerF[iPlayer][InvisibleTime] > 0.0)
		kc_player_uninvision(iPlayer)

	fake_remove(iPlayer)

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
	else if (Player[iSubject][FakeSkeleton])
	{
		new iLen = formatex(szHints, charsmax(szHints), "%L^n", iPlayer,
			Player[iSubject][FakeMode] == MODE_FOLLOW ? "FAKE_MODE_FOLLOW" : "FAKE_MODE_LASTMOVE")
		if (Player[iSubject][CanSwap] && PlayerF[iSubject][InvisibleTime] <= 0.0)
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
	PlayerF[iPlayer][FakeRenderDelay] = 0.0

	if (iKnifeId != g_iKnifeId)
		shadow_remove_owned(iPlayer)
	else
		ninja_update_ability_target(iPlayer)

	fake_remove(iPlayer)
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

	for (new i = 1, Float:fDist; i <= MaxClients; i++)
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
		PlayerF[iPlayer][FakeRenderDelay] = 0.0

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

	PlayerF[iPlayer][FakeRenderDelay] = fGameTime + 0.1

	new plFlags = get_entvar(iPlayer, var_flags)
	if (!(plFlags & FL_ONGROUND) || (plFlags & FL_INWATER))
		return PLUGIN_CONTINUE

	new plBut = get_entvar(iPlayer, var_button)
	if ((plBut & IN_DUCK) && !(plFlags & FL_DUCKING))
		return PLUGIN_CONTINUE

	fake_remove(iPlayer)

	new iFakeSkeleton = rg_create_entity(SZ_INFO_TARGET)
	if (is_nullent(iFakeSkeleton))
		return PLUGIN_CONTINUE

	Player[iPlayer][FakeSkeleton] = iFakeSkeleton
	set_fake_params(iPlayer, iFakeSkeleton, fGameTime)

	new iFakeShell = rg_create_entity(SZ_INFO_TARGET)
	if (is_nullent(iFakeShell))
	{
		fake_remove(iPlayer)
		return PLUGIN_CONTINUE
	}

	Player[iPlayer][FakeShell] = iFakeShell
	set_entvar(iFakeShell, var_movetype, MOVETYPE_FOLLOW)
	set_entvar(iFakeShell, var_aiment, iFakeSkeleton)
	set_entvar(iFakeShell, var_classname, CLASSNAME_FAKEPART)
	set_entvar(iFakeShell, var_impulse, IMPULSE_FAKEPLAYER_SHELL)

	engfunc(EngFunc_SetModel, iFakeShell, fmt("models/player/%s/%s.mdl",
		CUSTOM_PLAYER_MODEL, CUSTOM_PLAYER_MODEL))

	set_entvar(iFakeShell, var_body, get_entvar(iPlayer, var_body))
	set_entvar(iFakeShell, var_skin, get_entvar(iPlayer, var_skin))

	set_entvar(iFakeShell, var_rendermode, kRenderTransAlpha)
	set_entvar(iFakeShell, var_renderamt, 0.1)

	new iFakeKnife = rg_create_entity(SZ_INFO_TARGET)
	if (is_nullent(iFakeKnife))
	{
		fake_remove(iPlayer)
		return PLUGIN_CONTINUE
	}

	set_entvar(iFakeKnife, var_movetype, MOVETYPE_FOLLOW)
	set_entvar(iFakeKnife, var_rendermode, kRenderNormal)
	set_entvar(iFakeKnife, var_aiment, iFakeSkeleton)
	set_entvar(iFakeKnife, var_classname, CLASSNAME_FAKEPART)

	set_entvar(iFakeKnife, var_modelindex, g_pKnifePMdl)

	new iHatEnt = kc_player_get_hat_ent(iPlayer)
	new iFakeHat = iHatEnt ? rg_create_entity(SZ_INFO_TARGET) : NULLENT
	if (!is_nullent(iFakeHat))
	{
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
	for (new i = 1; i <= MaxClients; i++)
		fake_remove(i)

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

set_fake_params(iOwner, iFake, Float:fNow)
{
	if (g_bMimicModel)
		engfunc(EngFunc_SetModel, iFake, MODEL_MIMIC)
	else
		engfunc(EngFunc_SetModel, iFake, MODEL_PLAYER_ANIMATIONS)

	set_entvar(iFake, var_classname, CLASSNAME_FAKEPLAYER)
	set_entvar(iFake, var_impulse, IMPULSE_FAKEPLAYER)
	set_entvar(iFake, var_team, Player[iOwner][Team])
	set_entvar(iFake, var_fakeowner, iOwner)
	set_entvar(iFake, var_fake_expiry, fNow + TIME_FAKE)
	set_entvar(iFake, var_movetype, MOVETYPE_PUSHSTEP)
	set_entvar(iFake, var_solid, SOLID_TRIGGER)
	set_entvar(iFake, var_rendermode, kRenderTransAlpha)
	set_entvar(iFake, var_renderamt, 0.0)
	set_entvar(iFake, var_takedamage, DAMAGE_YES)
	set_entvar(iFake, var_health, 1.0)

	Player[iOwner][FakeMode] = MODE_LASTMOVE
	Player[iOwner][FakeButtons] = get_entvar(iOwner, var_button)
	PlayerF[iOwner][FakeSolidDelay] = fNow + 0.1
	fake_place(iOwner, iFake, fNow)

	static bool:bRegistered
	if (!bRegistered)
	{
		RegisterHamFromEntity(Ham_TakeDamage, iFake, "fw_FakeDamage")
		bRegistered = true
	}

	SetThink(iFake, "fakeplayer_update")
	SetTouch(iFake, "fakeplayer_touch")
	set_entvar(iFake, var_nextthink, fNow + 0.001)
}

fake_set_hull(iFake, bool:bDuck)
{
	if (bDuck)
		engfunc(EngFunc_SetSize, iFake, {-16.0, -16.0, -18.0}, {16.0, 16.0, 18.0})
	else
		engfunc(EngFunc_SetSize, iFake, {-16.0, -16.0, -36.0}, {16.0, 16.0, 36.0})
}

fake_place(iOwner, iFake, Float:fNow)
{
	Player[iOwner][FakeDucked] = (get_entvar(iOwner, var_flags) & FL_DUCKING) != 0
	fake_set_hull(iFake, Player[iOwner][FakeDucked])
	get_entvar(iOwner, var_origin, PlayerF[iOwner][FakeLastOrigin])
	engfunc(EngFunc_SetOrigin, iFake, PlayerF[iOwner][FakeLastOrigin])
	set_entvar(iFake, var_flags, get_entvar(iFake, var_flags) | FL_ONGROUND)
	set_entvar(iFake, var_groundentity, get_entvar(iOwner, var_groundentity))
	set_entvar(iFake, var_gravity, GRAVITY)
	set_entvar(iFake, var_friction, 0.0)
	PlayerF[iOwner][FakeLastTime] = fNow
	PlayerF[iOwner][FakeStepCheck] = 0.0
	PlayerF[iOwner][FakeStepDistance] = 0.0
	PlayerF[iOwner][FakeFrame] = 0.0
	Player[iOwner][FakeLastGait] = PLAYER_SEQ_DUMMY
	fake_capture(iOwner, iFake, fNow)
	set_entvar(iFake, var_velocity, PlayerF[iOwner][FakeVelocity])
	fake_animate(iOwner, iFake, fNow, 0.0, 0.0, true)
}

fake_swap(iOwner, iFake, Float:fNow)
{
	if (PlayerF[iOwner][FakeSolidDelay] || !(get_entvar(iOwner, var_flags) & FL_ONGROUND)
		|| !(get_entvar(iFake, var_flags) & FL_ONGROUND))
		return

	new Float:vDest[3], Float:vView[3], Float:vVelocity[3]
	get_entvar(iFake, var_origin, vDest)
	new bool:bDuck = (get_entvar(iOwner, var_flags) & FL_DUCKING) != 0
	if (bDuck != Player[iOwner][FakeDucked])
		vDest[2] += bDuck ? -18.0 : 18.0

	if (!shadow_is_hull_vacant(vDest, bDuck ? HULL_HEAD : HULL_HUMAN, iFake))
		return

	get_entvar(iFake, var_velocity, vVelocity)
	xs_vec_copy(PlayerF[iOwner][FakeView], vView)
	new iGround = get_entvar(iFake, var_groundentity)
	fake_place(iOwner, iFake, fNow)
	engfunc(EngFunc_SetOrigin, iOwner, vDest)
	set_entvar(iOwner, var_groundentity, iGround)
	set_entvar(iOwner, var_velocity, vVelocity)
	set_entvar(iOwner, var_v_angle, vView)
	set_entvar(iOwner, var_angles, vView)
	set_entvar(iOwner, var_fixangle, 1)
	Player[iOwner][CanSwap] = 0
}

// The same straight aim can alternate between 127 and 128 when walking backwards.
// Keep one sequence at the center so the client doesn't restart its transition.
fake_aim(iBlend)
{
	return iBlend == 127 ? 128 : iBlend
}

fake_capture(iOwner, iFake, Float:fNow)
{
	get_entvar(iOwner, var_velocity, PlayerF[iOwner][FakeVelocity])
	get_entvar(iOwner, var_v_angle, PlayerF[iOwner][FakeView])
	Player[iOwner][FakeGait] = get_entvar(iOwner, var_gaitsequence)
	Player[iOwner][FakeBackward] = Float:get_member(iOwner, m_flGaitMovement) < 0.0
	Player[iOwner][FakeYaw] = fake_aim(get_entvar(iOwner, var_blending, 0))
	Player[iOwner][FakePitch] = fake_aim(get_entvar(iOwner, var_blending, 1))

	new Float:vAngles[3]
	vAngles[1] = get_member(iOwner, m_flGaityaw)
	if (vAngles[1] > 180.0)
		vAngles[1] -= 360.0
	else if (vAngles[1] < -180.0)
		vAngles[1] += 360.0
	set_entvar(iFake, var_angles, vAngles)

	new iSeq = get_entvar(iOwner, var_sequence)
	PlayerF[iOwner][FakeAttackEnd] = 0.0
	if (iSeq == KNIFE_SLASH || iSeq == KNIFE_SLASH_CROUCH)
	{
		Player[iOwner][FakeSlashDucked] = iSeq == KNIFE_SLASH_CROUCH
		new Float:fFrame = get_entvar(iOwner, var_frame)
		PlayerF[iOwner][FakeAttackEnd] = fNow + (256.0 - fFrame) / FAKE_ATTACK_RATE
	}
}

fake_duck(iOwner, iFake, bool:bGround)
{
	new bool:bDuck = (get_entvar(iOwner, var_flags) & FL_DUCKING) != 0
	if (Player[iOwner][FakeDucked] == bDuck)
		return

	new Float:vOrigin[3]
	get_entvar(iFake, var_origin, vOrigin)
	if (bGround)
		vOrigin[2] += bDuck ? -18.0 : 18.0

	if (!bDuck && !shadow_is_hull_vacant(vOrigin, HULL_HUMAN, iFake))
		return

	Player[iOwner][FakeDucked] = bDuck
	fake_set_hull(iFake, bDuck)
	engfunc(EngFunc_SetOrigin, iFake, vOrigin)
}

// PUSHSTEP slides against a stair riser. Sweep up, across and down only when
// the last grounded move was blocked. Never lift through a wall or onto a player.
bool:fake_step_up(iOwner, iFake, Float:fDelta, Float:vOrigin[3])
{
	new Float:vUp[3], Float:vForward[3], Float:vDown[3], Float:vHit[3]
	new iHull = Player[iOwner][FakeDucked] ? HULL_HEAD : HULL_HUMAN
	xs_vec_copy(vOrigin, vUp)
	vUp[2] += get_pcvar_float(g_pStepSize)
	engfunc(EngFunc_TraceHull, vOrigin, vUp, DONT_IGNORE_MONSTERS, iHull, iFake, 0)
	if (get_tr2(0, TR_StartSolid) || get_tr2(0, TR_AllSolid))
		return false

	get_tr2(0, TR_vecEndPos, vUp)
	xs_vec_mul_scalar(PlayerF[iOwner][FakeVelocity], fDelta, vForward)
	xs_vec_add(vUp, vForward, vForward)
	vForward[2] = vUp[2]
	engfunc(EngFunc_TraceHull, vUp, vForward, DONT_IGNORE_MONSTERS, iHull, iFake, 0)
	new Float:fFraction
	get_tr2(0, TR_flFraction, fFraction)
	if (get_tr2(0, TR_StartSolid) || fFraction < 1.0)
		return false

	xs_vec_copy(vForward, vDown)
	vDown[2] = vOrigin[2]
	engfunc(EngFunc_TraceHull, vForward, vDown, DONT_IGNORE_MONSTERS, iHull, iFake, 0)
	new iGround = get_tr2(0, TR_pHit)
	get_tr2(0, TR_vecPlaneNormal, vHit)
	if (get_tr2(0, TR_StartSolid) || vHit[2] < 0.7 || iGround < 0 || is_entity_player(iGround))
		return false

	get_tr2(0, TR_vecEndPos, vHit)
	if (vHit[2] <= vOrigin[2] + 0.01)
		return false

	xs_vec_copy(vHit, vOrigin)
	engfunc(EngFunc_SetOrigin, iFake, vOrigin)
	set_entvar(iFake, var_groundentity, iGround)
	return true
}

// The engine's corner checks only see world brushes. Keep contact with solid
// platforms while walking across them, without cancelling a real jump or fall.
bool:fake_on_platform(iOwner, iFake, const Float:vOrigin[3])
{
	new Float:vEnd[3], Float:vNormal[3]
	xs_vec_copy(vOrigin, vEnd)
	vEnd[2] -= 2.0
	new iHull = Player[iOwner][FakeDucked] ? HULL_HEAD : HULL_HUMAN
	engfunc(EngFunc_TraceHull, vOrigin, vEnd, DONT_IGNORE_MONSTERS, iHull, iFake, 0)
	new iGround = get_tr2(0, TR_pHit)
	get_tr2(0, TR_vecPlaneNormal, vNormal)
	if (iGround <= 0 || get_tr2(0, TR_StartSolid) || vNormal[2] < 0.7)
		return false

	set_entvar(iFake, var_groundentity, iGround)
	return true
}

public fakeplayer_update(iFake)
{
	new iOwner = get_entvar(iFake, var_fakeowner)
	if (!(1 <= iOwner <= MaxClients) || Player[iOwner][FakeSkeleton] != iFake)
		return

	new Float:fNow = get_gametime()
	if (fNow >= get_entvar(iFake, var_fake_expiry) || !Player[iOwner][IsAlive])
	{
		fake_remove(iOwner)
		return
	}

	new Float:vOrigin[3], Float:vVelocity[3]
	get_entvar(iFake, var_origin, vOrigin)
	get_entvar(iFake, var_velocity, vVelocity)
	new Float:fDistance = xs_vec_distance_2d(vOrigin, PlayerF[iOwner][FakeLastOrigin])
	new Float:fDelta = fNow - PlayerF[iOwner][FakeLastTime]
	PlayerF[iOwner][FakeLastTime] = fNow

	new iFlags = get_entvar(iFake, var_flags)
	new bool:bGround = (iFlags & FL_ONGROUND) != 0
	if (!bGround && vVelocity[2] == 0.0 && !PlayerF[iOwner][FakeSolidDelay] && fake_on_platform(iOwner, iFake, vOrigin))
	{
		iFlags |= FL_ONGROUND
		set_entvar(iFake, var_flags, iFlags)
		bGround = true
	}

	if (bGround && fDelta <= 0.05 && !PlayerF[iOwner][FakeSolidDelay] && fNow >= PlayerF[iOwner][FakeStepCheck]
		&& fDistance + 0.01 < xs_vec_len_2d(PlayerF[iOwner][FakeVelocity]) * fDelta * 0.75)
	{
		if (fake_step_up(iOwner, iFake, fDelta, vOrigin))
			fDistance = xs_vec_distance_2d(vOrigin, PlayerF[iOwner][FakeLastOrigin])
		else
			PlayerF[iOwner][FakeStepCheck] = fNow + 0.08
	}
	xs_vec_copy(vOrigin, PlayerF[iOwner][FakeLastOrigin])

	new bool:bFollow = Player[iOwner][FakeMode] == MODE_FOLLOW
	new bool:bWasMoving = xs_vec_len_2d(PlayerF[iOwner][FakeVelocity]) > 1.0
	new Float:fGravity = GRAVITY
	if (bFollow)
	{
		fGravity = get_entvar(iOwner, var_gravity)
		if (fGravity <= 0.0)
			fGravity = 1.0

		new Float:fPreviousZ = PlayerF[iOwner][FakeVelocity][2]
		fake_capture(iOwner, iFake, fNow)
		fake_duck(iOwner, iFake, bGround)

		// Copy takeoff once. The clone has its own floor, ceiling and landing time.
		new Float:fVertical = PlayerF[iOwner][FakeVelocity][2]
		if (get_entvar(iOwner, var_movetype) == MOVETYPE_FLY || get_entvar(iOwner, var_waterlevel) >= 2)
		{
			vVelocity[2] = fVertical
			fGravity = 0.000001
		}
		else if (bGround && fPreviousZ <= 0.0 && fVertical > 0.0 && !(get_entvar(iOwner, var_flags) & FL_ONGROUND))
		{
			// PM already integrated one tick. PUSHSTEP applies a full tick before moving.
			new Float:fTick = floatmin(fDelta, 0.025)
			vVelocity[2] = fVertical + 1.5 * fTick * fGravity * get_pcvar_float(g_pGravity)
		}

		if (bGround && vVelocity[2] > 0.0)
		{
			set_entvar(iFake, var_flags, iFlags & ~FL_ONGROUND)
			set_entvar(iFake, var_groundentity, 0)
		}
	}

	if (PlayerF[iOwner][FakeSolidDelay] && fNow >= PlayerF[iOwner][FakeSolidDelay])
	{
		get_entvar(iFake, var_origin, vOrigin)
		if (shadow_is_hull_vacant(vOrigin, Player[iOwner][FakeDucked] ? HULL_HEAD : HULL_HUMAN, iFake))
		{
			set_entvar(iFake, var_solid, SOLID_BBOX)
			engfunc(EngFunc_SetOrigin, iFake, vOrigin)
			PlayerF[iOwner][FakeSolidDelay] = 0.0
		}
		else
			PlayerF[iOwner][FakeSolidDelay] = fNow + 0.1
	}

	vVelocity[0] = PlayerF[iOwner][FakeVelocity][0]
	vVelocity[1] = PlayerF[iOwner][FakeVelocity][1]
	// Player movement already applied ground friction. PUSHSTEP resets it each tick.
	set_entvar(iFake, var_friction, 0.0)
	set_entvar(iFake, var_gravity, fGravity)
	set_entvar(iFake, var_velocity, vVelocity)
	fake_animate(iOwner, iFake, fNow, fDelta, fDistance, bFollow, bWasMoving)
	set_entvar(iFake, var_nextthink, fNow + 0.001)
}

fake_animate(iOwner, iFake, Float:fNow, Float:fDelta, Float:fDistance, bool:bSync, bool:bWasMoving = false)
{
	new iGait = Player[iOwner][FakeGait]
	new bool:bDuck = Player[iOwner][FakeDucked]
	new bool:bMoving = xs_vec_len_2d(PlayerF[iOwner][FakeVelocity]) > 1.0 && (!bWasMoving || fDistance > fDelta)

	if (get_entvar(iFake, var_waterlevel) >= 2)
		iGait = bMoving ? PLAYER_SEQ_SWIM : PLAYER_SEQ_TREADWATER
	else if (!(get_entvar(iFake, var_flags) & FL_ONGROUND))
		iGait = bDuck ? PLAYER_SEQ_JUMP_CROUCH : PLAYER_SEQ_JUMP
	else if (!bMoving)
		iGait = bDuck ? PLAYER_SEQ_IDLE_CROUCH : PLAYER_SEQ_IDLE
	else if (bDuck)
		iGait = PLAYER_SEQ_RUN_CROUCH
	else if (iGait != PLAYER_SEQ_WALK && iGait != PLAYER_SEQ_RUN)
		iGait = xs_vec_len_2d(PlayerF[iOwner][FakeVelocity]) > 135.0 ? PLAYER_SEQ_RUN : PLAYER_SEQ_WALK

	if (iGait == PLAYER_SEQ_RUN)
	{
		PlayerF[iOwner][FakeStepDistance] += fDistance
		if (PlayerF[iOwner][FakeStepDistance] >= 78.0)
		{
			PlayerF[iOwner][FakeStepDistance] = 0.0
			emit_sound(iFake, CHAN_BODY, STEP_SOUNDS[random(sizeof STEP_SOUNDS)], 1.0, ATTN_IDLE, 0, PITCH_NORM)
		}
	}
	else
		PlayerF[iOwner][FakeStepDistance] = 0.0

	// m_flGaitframe is in source frames. Studio entities use a normalized 0..255 frame.
	new Float:fRate = 1.0
	if (FAKE_STRIDE[iGait] && fDelta > 0.0)
		fRate = floatmin(4.0, fDistance / (fDelta * FAKE_STRIDE[iGait] * FAKE_FPS[iGait]) * FAKE_FRAMES[iGait])

	new Float:fFrame = PlayerF[iOwner][FakeFrame]
	if (bSync && iGait == Player[iOwner][FakeGait])
		fFrame = Float:get_member(iOwner, m_flGaitframe) * 256.0 / FAKE_FRAMES[iGait]
	else if (iGait != Player[iOwner][FakeLastGait])
		fFrame = 0.0
	else
	{
		new Float:fAdvance = fDelta * fRate * FAKE_FPS[iGait] * 256.0 / FAKE_FRAMES[iGait]
		fFrame += Player[iOwner][FakeBackward] && FAKE_STRIDE[iGait] ? -fAdvance : fAdvance
	}

	if (iGait == PLAYER_SEQ_JUMP || iGait == PLAYER_SEQ_JUMP_CROUCH)
		fFrame = floatmin(fFrame, 255.0)
	else if (fFrame >= 256.0 || fFrame < 0.0)
		fFrame -= floatround(fFrame / 256.0, floatround_floor) * 256.0
	PlayerF[iOwner][FakeFrame] = fFrame
	Player[iOwner][FakeLastGait] = iGait

	new bool:bAttack = PlayerF[iOwner][FakeAttackEnd] > fNow
	new iYaw = Player[iOwner][FakeYaw], iPitch = Player[iOwner][FakePitch], iSeq
	if (bAttack)
	{
		fFrame = floatclamp(256.0 - (PlayerF[iOwner][FakeAttackEnd] - fNow) * FAKE_ATTACK_RATE, 0.0, 255.0)
		fRate = 1.0
	}

	if (g_bMimicModel)
	{
		// Four adjacent yaw/pitch quadrants for each gait, then four for its slash.
		iSeq = (iGait - 1) * 8 + (bAttack ? 4 : 0)
		if (bAttack && iGait <= PLAYER_SEQ_JUMP_CROUCH)
		{
			// A swing can outlive a change of stance. Keep the original arm sequence.
			new bool:bOtherStance = Player[iOwner][FakeSlashDucked] != bDuck
			if (iGait >= PLAYER_SEQ_WALK)
			{
				// One byte indexes 16 arm keys x 16 leg phases. No auto-advance
				// between cells. Switch banks every 16 keys of the 41-frame slash.
				new iKey = floatround(fFrame * 40.0 / 256.0)
				new iBank = iKey / 16
				new iMove = iGait - PLAYER_SEQ_WALK
				if (bOtherStance)
					iSeq = 120 + iMove * 12 + iBank * 4
				else if (iBank)
					iSeq = 72 + iMove * 8 + (iBank - 1) * 4

				new Float:fLegFrames = iGait >= PLAYER_SEQ_JUMP ? 15.0 : 16.0
				new iPhase = floatround(PlayerF[iOwner][FakeFrame] * fLegFrames / 256.0) % 16
				fFrame = float((iKey % 16) * 16 + iPhase)
				fRate = 0.0
			}
			else if (bOtherStance)
				iSeq = 112 + (iGait - 1) * 4
		}
		iSeq += (iPitch >> 7) * 2 + (iYaw >> 7)
		set_entvar(iFake, var_blending, (iPitch & 127) * 2, 1)
	}
	else if (iGait <= PLAYER_SEQ_RUN_CROUCH)
		iSeq = (iGait - 1) * 2 + (bAttack ? 10 : 0) + (iYaw >> 7)
	else
	{
		iSeq = 22 + (iYaw >> 7)
		fFrame = PlayerF[iOwner][FakeFrame]
		fRate = 1.0
	}

	set_entvar(iFake, var_blending, (iYaw & 127) * 2, 0)
	set_entvar(iFake, var_sequence, iSeq)
	set_entvar(iFake, var_frame, floatclamp(fFrame, 0.0, 255.0))
	set_entvar(iFake, var_framerate, fRate)
	set_entvar(iFake, var_animtime, fNow)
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
