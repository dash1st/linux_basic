// PROTOTYPE - NOT FOR PRODUCTION
// Question: Is a one-tap rooftop runner fun on a phone screen?
// Date: 2026-11-30
//
// Every tuning value for Star Runner. Units: the world is 360 units tall;
// speeds are units per second.
window.CONFIG = {
  seed: 0,                                                            // 0 = new layout every run; any other number repeats the same layout
  startSpeed:      { value: 240,  min: 120, max: 500,  step: 10 },   // run speed at the start
  speedGain:       { value: 7,    min: 0,   max: 30,   step: 1 },    // speed added each second
  maxSpeed:        { value: 560,  min: 200, max: 900,  step: 10 },   // speed cap
  gravity:         { value: 1900, min: 800, max: 3500, step: 50 },   // pull while falling
  holdGravity:     { value: 0.55, min: 0.2, max: 1,    step: 0.05 }, // gravity multiplier while holding on the way up
  jumpVelocity:    { value: 600,  min: 300, max: 1000, step: 10 },   // first jump
  doubleJumpVelocity: { value: 520, min: 0, max: 1000, step: 10 },   // air jump (0 turns it off)
  coyoteTime:      { value: 0.09, min: 0,   max: 0.3,  step: 0.01 }, // jump still allowed this long after leaving a roof
  jumpBuffer:      { value: 0.12, min: 0,   max: 0.3,  step: 0.01 }, // early tap remembered this long before landing
  roofMin:         { value: 180,  min: 80,  max: 600,  step: 10 },   // shortest roof
  roofMax:         { value: 520,  min: 200, max: 1200, step: 10 },   // longest roof
  gapMin:          { value: 50,   min: 20,  max: 200,  step: 5 },    // narrowest gap
  gapSpeedFactor:  { value: 0.36, min: 0.1, max: 0.8,  step: 0.02 }, // widest gap = speed x this
  roofStep:        { value: 55,   min: 0,   max: 110,  step: 5 },    // largest height change between roofs
  chimneyChance:   { value: 0.45, min: 0,   max: 1,    step: 0.05 }, // chance a roof gets a chimney
  crowChance:      { value: 0.35, min: 0,   max: 1,    step: 0.05 }, // chance a roof gets a crow
  crowStartScore:  { value: 250,  min: 0,   max: 2000, step: 50 },   // crows appear after this score
  starChance:      { value: 0.7,  min: 0,   max: 1,    step: 0.05 }, // chance a roof gets a star arc
  starPoints:      { value: 25,   min: 0,   max: 200,  step: 5 },    // points per star
  chimneyMaxH:     { value: 54,   min: 30,  max: 90,   step: 2 },    // tallest chimney (shortest is 28)

  // heroes — knight (방패기사)
  shields:         { value: 1,    min: 0,   max: 3,    step: 1 },    // hits the knight's shield takes per run
  shieldInvuln:    { value: 1.0,  min: 0.2, max: 3,    step: 0.1 },  // blink time after the shield breaks
  specialStars:    { value: 10,   min: 1,   max: 40,   step: 1 },    // stars that fill the special gauge
  chargeTime:      { value: 3.0,  min: 0.5, max: 8,    step: 0.25 }, // how long the charge lasts
  chargeSpeed:     { value: 1.5,  min: 1,   max: 3,    step: 0.05 }, // run speed multiplier while charging
  smashPoints:     { value: 20,   min: 0,   max: 200,  step: 5 },    // points for each chimney or crow smashed
};
