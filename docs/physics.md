# Why can two jumps on the same floor differ by a step?

## Ground contact allows a small gap

As you descend, the engine advances your position in discrete steps and checks for ground. It can mark you grounded while a small gap remains. The size of that gap can vary from one landing to the next.

Jump again immediately and the next jump inherits that small difference. With the same vertical speed and gravity, the higher start may leave you just outside the landing range at the end of a step. You then spend another step in the air. This can produce alternating short and long hops without a random choice of flight time.

A **step** is one player movement update. At 100 tick each step advances simulation time by 0.01 seconds. Count movement updates when comparing logs. Subtracting server tick numbers can give a different count.

## Why correct at takeoff?

After landing, a player can stop, walk, crouch or leave the platform. PLF waits for the engine to process a jump request before checking support. If the checks pass, it sets the starting height for that step. The engine continues to handle gravity, air movement and collisions.

The reference is the endpoint of a downward sweep of the player hull. That endpoint can differ from the floor coordinate shown in a map editor.

| Mode | Offset above reference | Target on level ground |
|---|---:|---|
| Short | 0.490u | Reach landing range on step 74 |
| Long | 1.500u | Reach landing range on step 75 |

## How does a small offset change the cycle?

Take upward as positive. For unobstructed flight between equal-height floors, let $h$ be the initial offset, $v$ the vertical speed used for the first displacement, $g$ the gravity and $\Delta t$ the duration of a step. After $n$ steps the model gives

$$
H(n)=h+n v \Delta t-\frac{n(n-1)}{2} g(\Delta t)^2
$$

Check when the log samples vertical speed. Here $v$ is the vertical speed at successful takeoff, used for the first displacement. At 100 tick with gravity 800, a half-step of gravity reduces speed by $g\Delta t/2=4\thinspace\mathrm{u/s}$. A later reading cannot be substituted directly.

### Why is the landing threshold 1.96875u?

The disassembly and read-only data for the [supported server build](setup.md) confirm two values.

| Location | Value | Use |
|---|---:|---|
| `CGameMovement::CategorizePosition` in `server_srv.so` | 2u | Subtracts 2u from the current Z coordinate to obtain the endpoint of the downward probe |
| `CM_ClipBoxToBrush<false>` in `engine_srv.so` | 0.03125u (1/32u) | Applies a clipping tolerance when calculating the fraction of a movement path at which contact occurs |

The two values serve different purposes. Geometry determines whether the probe reaches the floor. Clipping can affect where the player stops. For example, `IntersectRayWithBoxBrush` checks geometric intersection before adjusting the interval for tolerance. Adding that tolerance to the probe length would conflate the two operations.

**Why subtract the gap?** Let $Z_f$ be the height of the collision plane and $Z_r$ the height of the player origin at rest. The level-ground model uses a gap of $\varepsilon=1/32\thinspace\mathrm{u}$ and measures height from $Z_r$. Applying this model to PLF assumes that the downward hull trace ends at the same reference height on that floor.

For a downward probe of length $D=2\thinspace\mathrm{u}$ starting at height $Z$, the geometric condition for reaching the plane is $Z-D\le Z_f$. The model measures $H=Z-Z_r$ from the reference. The distance to the collision plane therefore includes the gap as well.

$$
Z_r=Z_f+\varepsilon,\qquad H+\varepsilon\le D
$$

$$
L=D-\varepsilon=2-\frac{1}{32}=1.96875\thinspace\mathrm{u}
$$

For example, take a collision plane at 96u, a reference at 96.03125u and a player origin at 98u. A 2u probe just reaches the plane. The origin is 1.96875u above the reference. Subtracting 1/32u changes the origin of measurement while the probe length remains 2u.

**Server measurements**

I recorded 530 successful jumps on level ground in `de_dust2`. The resting reference height was 96.03125u. For each jump, I used the measured takeoff height and vertical speed and counted the takeoff update as step 1. The predicted landing step was the first descending step satisfying $H(n)\le L$. The observed landing step was the first update that restored ground contact.

| Effective threshold | Matching landing steps | Match rate |
|---|---:|---:|
| 2.00000u | 451 / 530 | 85.09% |
| 1.96875u | 530 / 530 | 100% |

Stamina and initial speed varied across these trials. They test the threshold and cannot establish the 74/75-step distribution for standard jumps. Nearby thresholds can predict the same integer steps, so the trajectories alone cannot uniquely identify the internal collision procedure. PLF adjusts takeoff height and leaves landing detection to the engine.

### Which takeoff heights give a particular landing step?

Solving $H(n)=L$ gives the critical takeoff offset for step $n$.

$$
h_{\mathrm{crit}}(n)=L-nv\Delta t+\frac{n(n-1)}{2}g(\Delta t)^2
$$

For consecutive descending steps, the first crossing from above the threshold to at or below it occurs on step $n$ when

$$
h_{\mathrm{crit}}(n-1)<h\le h_{\mathrm{crit}}(n)
$$

Calculations below use the full first-step speed of 293.9933776855469 u/s. With $\Delta t=0.01\thinspace\mathrm{s}$, $g=800\thinspace\mathrm{u/s^2}$, $v\approx293.99338\thinspace\mathrm{u/s}$ and the derived $L=1.96875\thinspace\mathrm{u}$, we get $h_{\mathrm{crit}}(74)\approx0.49365\thinspace\mathrm{u}$.

Short leaves a margin below that boundary for floating-point rounding. Long keeps the player above landing range at the end of step 74. The boundary depends on these assumptions and can change outside this model.

### How far can 0.001u move the landing point?

The critical offsets for steps 73, 74 and 75 are approximately −2.40642u, 0.49365u and 3.47372u. Ignoring rounding, 0.493u and 0.494u fall on opposite sides of the step-74 boundary. The predicted landing times differ by a full 0.01 seconds. At a constant 1000 u/s in a straight line, the landing points are about 10u apart.

The boundary shifts with initial speed. Holding other parameters fixed, increasing the first vertical speed by 0.01 u/s lowers the step-74 boundary by 0.0074u. Check takeoff conditions before comparing scans.

### Why can short and long hops alternate?

Measured from takeoff, vertical displacement is about +1.47510u after 74 steps and −1.50497u after 75. A low start can yield ground contact on step 74 with some height left over. Jumping immediately from that height can add a step to the next flight. On step 75, floor contact can bring the player back to a lower position.

Holding other state fixed, write successive takeoff heights as $h_{k+1}=F(h_k)$. Two distinct heights that map to each other form a period-two cycle. The map $F$ includes contact and processing before the next jump, so free flight alone cannot guarantee alternation. PLF resets $h_k$ on eligible jumps, breaking this transfer of height.

## Numerical boundary and safety margin

**This offline floating-point scan loads no map and runs no game engine.** The threshold stays fixed at 1.96875u while the same takeoff offset is tested at different world heights to measure the effect of rounding on step 74.

The spacing between representable single-precision (float32) values varies with absolute height. The script generates 2,093,376 reference heights and tests all four offsets at each height. It performs 74 updates in world coordinates, subtracts the reference, then compares the resulting relative height with $L$.

Define the excess as:

$$
d = H(74) - L
$$

The scan classifies each sample as:

- $d < 0$: below the model threshold.
- $d = 0$: exactly equal to the threshold.
- $d > 0$: still above the threshold.

| Takeoff offset | Above threshold | Equal to threshold | Below threshold |
|---|---:|---:|---:|
| 0.450u | 0 | 0 | 2,093,376 (100%) |
| 0.490u | 0 | 0 | 2,093,376 (100%) |
| 0.493u | 769 (0.04%) | 520,665 (24.87%) | 1,571,942 (75.09%) |
| 0.494u | 789,550 (37.72%) | 1,302,476 (62.22%) | 1,350 (0.06%) |

Percentages describe this grid of heights. They do not estimate how often a player will encounter an outcome. Equality means only that the computed height equals $L$. The 0.450u, 0.493u and 0.494u offsets are comparisons. Short uses 0.490u.

Run `python3 tools/scan.py` from the project root. It samples base heights from −16384u up to but excluding 16325u in increments of 1/64u, then adds 1/32u to each base to define the reference. The theoretical margin at 0.490u is about 0.003651u. After rounding, the closest sample still fell **0.001465u** below the threshold. This minimum applies only to the sampled set.

![Numerical boundary and safety margin](img/numerical-boundary.svg)

![At the end of step 74, which jump can land?](img/landing.svg)

## Why does Long correspond to step 75?

Using the same parameters and `Long = 1.500u`, the end-of-step-74 height is:

$$
H(74)=1.500+1.47509949\approx2.97509949\thinspace\mathrm{u}
$$

It remains above the model threshold `L=1.96875u`. At the end of step 75:

$$
H(75)=1.500+75v\Delta t-\frac{75\times74}{2}g(\Delta t)^2
\approx-0.00496674\thinspace\mathrm{u}
$$

Thus, in this free-flight model, the player is still outside the landing range after step 74 and has crossed it by the end of step 75. The negative value is an **unconstrained theoretical position**; it does not mean that the player must penetrate the floor in actual gameplay.

Setting the step-75 free-flight endpoint exactly at the reference (`H(75)=0`) gives:

$$
h_{75,0}=\frac{75\times74}{2}g(\Delta t)^2-75v\Delta t
\approx1.50496674\thinspace\mathrm{u}
$$

Several takeoff offsets yield a landing on step 75. Long uses 1.500u, about 0.00497u below the value above, so the free-flight endpoint on step 75 lies close to the reference.

| Mode | Takeoff offset | End of step 74 | End of step 75 | Model prediction |
|---|---:|---:|---:|---|
| Short | 0.490u | 1.96509949u (below L) | — | 74 steps |
| Long | 1.500u | 2.97509949u (above L) | -0.00496674u | 75 steps |

These values apply only to the stated 100-tick, gravity-800, vertical-velocity, level-ground and unobstructed-flight assumptions. Actual contact remains governed by engine collision and ground detection.

## Does Long reach a higher peak?

With the same reference, initial vertical speed and gravity, both modes rise the same distance from their respective starting positions. During shared free flight the height difference stays equal to the difference in offsets. Long therefore peaks **1.010u** higher above the floor than Short. That can matter under a low ceiling.

## Which mode accelerates faster?

Align movement steps when comparing horizontal acceleration. If $\mathbf v_k$ is the horizontal velocity used for displacement on step $k$, and no teleport or other position correction occurs, horizontal displacement over $N$ steps is

$$
\mathbf x_N-\mathbf x_0=\Delta t\sum_{k=0}^{N-1}\mathbf v_k
$$

A controlled acceleration test on `bhop_0secondstrafemap` used 100 tick, gravity 800 and air acceleration 1000. At each initial horizontal speed (250 and 1700 u/s), the player completed 100 consecutive jumps per mode.

The 600 jumps covered 44,700 movement steps. At both speeds, Off alternated between 74 and 75 steps. Short held at 74 and Long at 75. At each speed, the horizontal velocity components matched within logging precision on every one of the first 7400 shared steps. Runway resets changed coordinates, so the comparison used velocity sequences. Long took about one second longer than Short to complete 100 hops. Comparing final speeds at that jump count includes the extra time available to accelerate.

For example, starting at 250 u/s, all three modes reached about 2592.76 u/s after 7400 steps. At the end of jump 100, Short read 2592.76 u/s and Long read 2610.06 u/s. Those readings are 100 movement steps apart.

## What if the target is at a different height?

Let $\Delta z$ be the target reference height minus the starting reference height. If the player is already above the platform on descent and both surfaces use the same threshold, then

$$
H_{\mathrm{target}}(n)=H(n)-\Delta z
$$

$$
h_{\mathrm{crit}}(n,\Delta z)=h_{\mathrm{crit}}(n,0)+\Delta z
$$

For a target 1u higher, the step-74 boundary rises to about 1.49365u. This vertical calculation cannot determine whether the player clears the side or reaches the platform in time.

## Why can a route still change?

At the same horizontal speed, an extra airborne step moves ground contact farther along the route. A raised platform might catch the player earlier on descent or block them on ascent. Overhead collisions, uncrouching and boost triggers can also change the trajectory.

To judge a route, look at where and when the player contacts the platform. Peak height and jump count alone cannot tell you whether the player lands on it.

[简体中文](physics.zh-CN.md)
