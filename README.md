# Precision LandFix

[简体中文](README.zh-CN.md) · [How it works](docs/physics.md) · [Server setup](docs/setup.md)

On the same flat stretch of ground, consecutive jumps can land one movement step early on one hop and one step late on the next—even while jump is held. The faster you move, the more noticeably that single step can affect your landing point.

Precision LandFix (PLF) is a SourceMod plugin for Counter-Strike: Source (CS:S). At takeoff, it uses the ground beneath the player as its reference and standardizes the starting height of that jump, making consecutive jumps between level platforms more consistent.

**Scope**　Requires the [verified Linux i386 (32-bit) server build](docs/setup.md), 100 tick and gravity 800. Here u denotes a game distance unit, u/s measures speed and Z is the vertical axis.

## How far can one step move you?

On a 100-tick server, **one movement step is 0.01 seconds**. At a horizontal speed of 1,000 u/s in a straight line, spending one extra step in the air moves the landing point forward by about 10 units. When jumping toward a narrow platform, that distance may help you reach the near edge—or carry you past the far edge.

PLF adjusts only the Z coordinate of the takeoff position. It does not directly change horizontal speed or choose your landing point for you.

![How far does one extra 0.01-second step move the landing point?](docs/img/distance.svg)

## Which rhythm should you choose?

| Mode | Typical cycle on level ground | Best suited to |
|---|---|---|
| Short | 74 steps, about 0.74 s | Players who want to land earlier and start the next jump sooner |
| Long (default) | 75 steps, about 0.75 s | Players who want one more step of airtime on each jump |
| Off | Determined by the engine | Preserving native takeoff behavior |

These cycle lengths apply to 100 tick, gravity 800, standing jumps, and an unobstructed path. When comparing speed between modes, compare the distance travelled over the same amount of time. Over 100 consecutive jumps, Long takes about one second longer than Short by itself.

## When is native behavior preserved?

PLF skips the adjustment in situations that do not meet its conditions, including slopes, edges without sufficient support, moving entities, and crouched takeoffs. Map boost zones continue to work according to their own map logic. Changing takeoff height may also change when a player enters or leaves those zones.

**Use one fixed ruleset on a timer server.** Changing the cycle may change which routes are possible. End active runs before switching settings, and keep records from different rulesets separate.

Players can enter `!plf status` to check the current mode. Server operators should first review the [supported server builds and installation steps](docs/setup.md).

[Release notes](RELEASE.md) · [Build and checks](docs/build.md) · [Credits](CREDITS.md) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Security policy](SECURITY.md)
