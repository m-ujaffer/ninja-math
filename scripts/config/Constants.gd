class_name Constants
extends RefCounted

const GAME_WIDTH := 960
const GAME_HEIGHT := 540

const PARALLAX_FACTORS := {
	"sky": 0.1,
	"mid": 0.4,
	"near": 0.7,
	"ground": 1.0,
}

const NINJA_X := GAME_WIDTH * 0.2
const GROUND_Y := GAME_HEIGHT - 80

const LIVES_MAX := 3
const SCORE_PER_CORRECT := 10

const ANSWER_DELAY_SEC := 1.5

const QUESTIONS_PER_LEVEL_BASE := 8

# Expert-mode enemy attacks: from EXPERT_ATTACK_MIN_LEVEL onward, up to
# EXPERT_ATTACK_MAX_ATTACKERS enemies per round may fire a projectile at the
# ninja; answering that enemy correctly before it lands deflects it.
const EXPERT_ATTACK_MIN_LEVEL := 5
const EXPERT_ATTACK_BASE_CHANCE := 0.15
const EXPERT_ATTACK_CHANCE_STEP := 0.03
const EXPERT_ATTACK_MAX_CHANCE := 0.6
const EXPERT_ATTACK_MAX_ATTACKERS := 1
const EXPERT_ATTACK_TELEGRAPH_SEC := 1.0
const EXPERT_ATTACK_TRAVEL_SEC := 1.3
# Extra time after every enemy has flown on-screen before an attack telegraph
# starts, so the player has actually had a moment to read all the choices.
const EXPERT_ATTACK_READ_BUFFER_SEC := 1.0
# Story Mode boss fights: 3 slow projectiles per wave, one correct answer.
# Projectile speed increases slightly per correct hit; hearts drop periodically.
const BOSS_BASE_PROJECTILE_SPEED := 90.0
const BOSS_PROJECTILE_SPEED_STEP := 5.0
const BOSS_HEART_DROP_INTERVAL := 3

const COMBO_THRESHOLDS := [3, 6, 10]
const SPEED_BONUS_WINDOW_SEC := 2.0
const SPEED_BONUS_POINTS := 5
const LEVEL_COMPLETE_BONUS_BASE := 50

const COLOR_CORRECT := Color(0x44 / 255.0, 0xcc / 255.0, 0x66 / 255.0)
const COLOR_WRONG := Color(0xff / 255.0, 0x44 / 255.0, 0x44 / 255.0)
const COLOR_NEUTRAL := Color(1, 1, 1)
const COLOR_UI_BG := Color(0x1a / 255.0, 0x1a / 255.0, 0x2e / 255.0)
const COLOR_UI_TEXT := Color(1, 1, 1)
const COLOR_EQUATION_BG := Color(0x2d / 255.0, 0x2d / 255.0, 0x44 / 255.0)
const COLOR_CARD_BG := Color(0x3a / 255.0, 0x3a / 255.0, 0x5c / 255.0)
