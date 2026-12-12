import Toybox.Lang;


// The settings' rows (design/DESIGN.md, 16.1): their order, names, values and defaults. Each
// setting is stored as an index into its values. The phone shows every row; the watch's menu groups
// them under submenus, the same in both editions, and only Premium's are live (16.3).
// tools/check-settings.py holds this to the design's table.
module SettingRows {

    const KEYS = [
        "steer",
        "layout",
        "aUp",
        "aStart",
        "aDown",
        "aBack",
        "aReset",
        "bUp",
        "bStart",
        "bDown",
        "bBack",
        "bReset",
        "cUp",
        "cStart",
        "cDown",
        "cBack",
        "cReset",
        "dUp",
        "dStart",
        "dDown",
        "dBack",
        "dReset",
        "tiltLevel",
        "tiltFire",
        "noseUp",
        "thrust",
        "kickTiming",
        "headings",
        "shake",
        "fireMode",
        "range",
        "selfShoot",
        "autoMode",
        "autoShoot",
        "autoRotate",
        "autoThrust",
        "shield",
        "recharge",
        "bounce",
        "asteroids",
        "astHits",
        "difficulty",
        "drag"
    ] as Array<String>;

    const DEFAULTS = [0, 0, 0, 1, 3, 2, 0, 2, 1, 0, 3, 0, 2, 3, 0, 1, 0, 1, 3, 0, 2, 0, 1, 2, 0, 1, 0, 1, 1, 0, 2, 0, 0, 0, 0, 0, 2, 1, 1, 0, 1, 1, 2] as Array<Number>;

    function indexOf(key as String) as Number {
        return KEYS.indexOf(key);
    }

    // The default of a setting, by its key.
    function defaultOf(key as String) as Number {
        return DEFAULTS[indexOf(key)];
    }

    function nameOf(row as Number) as ResourceId {
        switch (row) {
            case 0: return Rez.Strings.SettingSteer;
            case 1: return Rez.Strings.SettingLayout;
            case 2: return Rez.Strings.SettingAUp;
            case 3: return Rez.Strings.SettingAStart;
            case 4: return Rez.Strings.SettingADown;
            case 5: return Rez.Strings.SettingABack;
            case 6: return Rez.Strings.SettingAReset;
            case 7: return Rez.Strings.SettingBUp;
            case 8: return Rez.Strings.SettingBStart;
            case 9: return Rez.Strings.SettingBDown;
            case 10: return Rez.Strings.SettingBBack;
            case 11: return Rez.Strings.SettingBReset;
            case 12: return Rez.Strings.SettingCUp;
            case 13: return Rez.Strings.SettingCStart;
            case 14: return Rez.Strings.SettingCDown;
            case 15: return Rez.Strings.SettingCBack;
            case 16: return Rez.Strings.SettingCReset;
            case 17: return Rez.Strings.SettingDUp;
            case 18: return Rez.Strings.SettingDStart;
            case 19: return Rez.Strings.SettingDDown;
            case 20: return Rez.Strings.SettingDBack;
            case 21: return Rez.Strings.SettingDReset;
            case 22: return Rez.Strings.SettingTiltLevel;
            case 23: return Rez.Strings.SettingTiltFire;
            case 24: return Rez.Strings.SettingNoseUp;
            case 25: return Rez.Strings.SettingThrust;
            case 26: return Rez.Strings.SettingKickTiming;
            case 27: return Rez.Strings.SettingHeadings;
            case 28: return Rez.Strings.SettingShake;
            case 29: return Rez.Strings.SettingFireMode;
            case 30: return Rez.Strings.SettingRange;
            case 31: return Rez.Strings.SettingSelfShoot;
            case 32: return Rez.Strings.SettingAutoMode;
            case 33: return Rez.Strings.SettingAutoShoot;
            case 34: return Rez.Strings.SettingAutoRotate;
            case 35: return Rez.Strings.SettingAutoThrust;
            case 36: return Rez.Strings.SettingShield;
            case 37: return Rez.Strings.SettingRecharge;
            case 38: return Rez.Strings.SettingBounce;
            case 39: return Rez.Strings.SettingAsteroids;
            case 40: return Rez.Strings.SettingAstHits;
            case 41: return Rez.Strings.SettingDifficulty;
            case 42: return Rez.Strings.SettingDrag;
            default: return Rez.Strings.MenuSettings;
        }
    }

    function valuesOf(row as Number) as Array<ResourceId> {
        switch (row) {
            // steer
            case 0: return [Rez.Strings.SteerButtons, Rez.Strings.SteerTiltAndTap] as Array<ResourceId>;
            // layout
            case 1: return [Rez.Strings.LayoutA, Rez.Strings.LayoutB, Rez.Strings.LayoutC, Rez.Strings.LayoutD] as Array<ResourceId>;
            // aUp
            case 2: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // aStart
            case 3: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // aDown
            case 4: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // aBack
            case 5: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // aReset
            case 6: return [Rez.Strings.ResetKeep, Rez.Strings.ResetNow] as Array<ResourceId>;
            // bUp
            case 7: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // bStart
            case 8: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // bDown
            case 9: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // bBack
            case 10: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // bReset
            case 11: return [Rez.Strings.ResetKeep, Rez.Strings.ResetNow] as Array<ResourceId>;
            // cUp
            case 12: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // cStart
            case 13: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // cDown
            case 14: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // cBack
            case 15: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // cReset
            case 16: return [Rez.Strings.ResetKeep, Rez.Strings.ResetNow] as Array<ResourceId>;
            // dUp
            case 17: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // dStart
            case 18: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // dDown
            case 19: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // dBack
            case 20: return [Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionThrust, Rez.Strings.ActionFire] as Array<ResourceId>;
            // dReset
            case 21: return [Rez.Strings.ResetKeep, Rez.Strings.ResetNow] as Array<ResourceId>;
            // tiltLevel
            case 22: return [Rez.Strings.ButtonUp, Rez.Strings.ButtonStart, Rez.Strings.ButtonDown, Rez.Strings.ButtonBack] as Array<ResourceId>;
            // tiltFire
            case 23: return [Rez.Strings.ButtonUp, Rez.Strings.ButtonStart, Rez.Strings.ButtonDown, Rez.Strings.ButtonBack] as Array<ResourceId>;
            // noseUp
            case 24: return [Rez.Strings.NoseUpBrake, Rez.Strings.ActionFire] as Array<ResourceId>;
            // thrust
            case 25: return [Rez.Strings.ValueOff, Rez.Strings.ThrustKickOnTap] as Array<ResourceId>;
            // kickTiming
            case 26: return [Rez.Strings.KickTimingOnShortRelease, Rez.Strings.KickTimingOnPress] as Array<ResourceId>;
            // headings
            case 27: return [Rez.Strings.Headings16, Rez.Strings.Headings32, Rez.Strings.Headings64] as Array<ResourceId>;
            // shake
            case 28: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // fireMode
            case 29: return [Rez.Strings.FireSingle, Rez.Strings.FireContinuous] as Array<ResourceId>;
            // range
            case 30: return [Rez.Strings.RangeHalfR, Rez.Strings.Range1R, Rez.Strings.RangeOneandhalfR, Rez.Strings.Range2R] as Array<ResourceId>;
            // selfShoot
            case 31: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // autoMode
            case 32: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // autoShoot
            case 33: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // autoRotate
            case 34: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // autoThrust
            case 35: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // shield
            case 36: return [Rez.Strings.ValueOff, Rez.Strings.Shield1S, Rez.Strings.Shield2S, Rez.Strings.ShieldPermanent] as Array<ResourceId>;
            // recharge
            case 37: return [Rez.Strings.Recharge2S, Rez.Strings.Recharge4S, Rez.Strings.Recharge8S] as Array<ResourceId>;
            // bounce
            case 38: return [Rez.Strings.BounceRigidShip, Rez.Strings.BounceByMass] as Array<ResourceId>;
            // asteroids
            case 39: return [Rez.Strings.ValueOn, Rez.Strings.ValueOff] as Array<ResourceId>;
            // astHits
            case 40: return [Rez.Strings.AstHitsPassThrough, Rez.Strings.AstHitsBounce, Rez.Strings.AstHitsSplit] as Array<ResourceId>;
            // difficulty
            case 41: return [Rez.Strings.DifficultyMoreRocks, Rez.Strings.DifficultyMoreAndFaster] as Array<ResourceId>;
            // drag
            case 42: return [Rez.Strings.DragNone, Rez.Strings.DragLight, Rez.Strings.DragArcade] as Array<ResourceId>;
            default: return [] as Array<ResourceId>;
        }
    }

}
