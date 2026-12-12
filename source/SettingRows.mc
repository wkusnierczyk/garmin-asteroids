import Toybox.Lang;


// The settings' rows (design/DESIGN.md, 16.1): their order, names, values and defaults. Each
// setting is stored as an index into its values. Both editions show every row; only Premium's are
// live (16.3). tools/check-settings.py holds this to the design's table.
module SettingRows {

    const KEYS = [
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
        "steer",
        "thrust",
        "kickTiming",
        "headings",
        "shake",
        "range",
        "selfShoot",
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

    const DEFAULTS = [0, 1, 2, 3, 4, 0, 4, 2, 1, 3, 0, 4, 3, 1, 2, 0, 0, 1, 0, 1, 1, 2, 0, 0, 0, 0, 2, 1, 1, 0, 1, 1, 2] as Array<Number>;

    function indexOf(key as String) as Number {
        return KEYS.indexOf(key);
    }

    // The default of a setting, by its key.
    function defaultOf(key as String) as Number {
        return DEFAULTS[indexOf(key)];
    }

    function nameOf(row as Number) as ResourceId {
        switch (row) {
            case 0: return Rez.Strings.SettingLayout;
            case 1: return Rez.Strings.SettingAUp;
            case 2: return Rez.Strings.SettingAStart;
            case 3: return Rez.Strings.SettingADown;
            case 4: return Rez.Strings.SettingABack;
            case 5: return Rez.Strings.SettingAReset;
            case 6: return Rez.Strings.SettingBUp;
            case 7: return Rez.Strings.SettingBStart;
            case 8: return Rez.Strings.SettingBDown;
            case 9: return Rez.Strings.SettingBBack;
            case 10: return Rez.Strings.SettingBReset;
            case 11: return Rez.Strings.SettingCUp;
            case 12: return Rez.Strings.SettingCStart;
            case 13: return Rez.Strings.SettingCDown;
            case 14: return Rez.Strings.SettingCBack;
            case 15: return Rez.Strings.SettingCReset;
            case 16: return Rez.Strings.SettingSteer;
            case 17: return Rez.Strings.SettingThrust;
            case 18: return Rez.Strings.SettingKickTiming;
            case 19: return Rez.Strings.SettingHeadings;
            case 20: return Rez.Strings.SettingShake;
            case 21: return Rez.Strings.SettingRange;
            case 22: return Rez.Strings.SettingSelfShoot;
            case 23: return Rez.Strings.SettingAutoShoot;
            case 24: return Rez.Strings.SettingAutoRotate;
            case 25: return Rez.Strings.SettingAutoThrust;
            case 26: return Rez.Strings.SettingShield;
            case 27: return Rez.Strings.SettingRecharge;
            case 28: return Rez.Strings.SettingBounce;
            case 29: return Rez.Strings.SettingAsteroids;
            case 30: return Rez.Strings.SettingAstHits;
            case 31: return Rez.Strings.SettingDifficulty;
            case 32: return Rez.Strings.SettingDrag;
            default: return Rez.Strings.MenuSettings;
        }
    }

    function valuesOf(row as Number) as Array<ResourceId> {
        switch (row) {
            // layout
            case 0: return [Rez.Strings.LayoutA, Rez.Strings.LayoutB, Rez.Strings.LayoutC] as Array<ResourceId>;
            // aUp
            case 1: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // aStart
            case 2: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // aDown
            case 3: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // aBack
            case 4: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // aReset
            case 5: return [Rez.Strings.ResetKeep, Rez.Strings.ResetNow] as Array<ResourceId>;
            // bUp
            case 6: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // bStart
            case 7: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // bDown
            case 8: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // bBack
            case 9: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // bReset
            case 10: return [Rez.Strings.ResetKeep, Rez.Strings.ResetNow] as Array<ResourceId>;
            // cUp
            case 11: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // cStart
            case 12: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // cDown
            case 13: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // cBack
            case 14: return [Rez.Strings.ActionNothing, Rez.Strings.ActionTurnLeft, Rez.Strings.ActionTurnRight, Rez.Strings.ActionFire, Rez.Strings.ActionKick, Rez.Strings.ActionLevel] as Array<ResourceId>;
            // cReset
            case 15: return [Rez.Strings.ResetKeep, Rez.Strings.ResetNow] as Array<ResourceId>;
            // steer
            case 16: return [Rez.Strings.SteerButtons, Rez.Strings.SteerTiltAndTap] as Array<ResourceId>;
            // thrust
            case 17: return [Rez.Strings.ValueOff, Rez.Strings.ThrustKickOnTap] as Array<ResourceId>;
            // kickTiming
            case 18: return [Rez.Strings.KickTimingOnShortRelease, Rez.Strings.KickTimingOnPress] as Array<ResourceId>;
            // headings
            case 19: return [Rez.Strings.Headings16, Rez.Strings.Headings32, Rez.Strings.Headings64] as Array<ResourceId>;
            // shake
            case 20: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // range
            case 21: return [Rez.Strings.RangeHalfR, Rez.Strings.Range1R, Rez.Strings.RangeOneandhalfR, Rez.Strings.Range2R] as Array<ResourceId>;
            // selfShoot
            case 22: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // autoShoot
            case 23: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // autoRotate
            case 24: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // autoThrust
            case 25: return [Rez.Strings.ValueOff, Rez.Strings.ValueOn] as Array<ResourceId>;
            // shield
            case 26: return [Rez.Strings.ValueOff, Rez.Strings.Shield1S, Rez.Strings.Shield2S, Rez.Strings.ShieldPermanent] as Array<ResourceId>;
            // recharge
            case 27: return [Rez.Strings.Recharge2S, Rez.Strings.Recharge4S, Rez.Strings.Recharge8S] as Array<ResourceId>;
            // bounce
            case 28: return [Rez.Strings.BounceRigidShip, Rez.Strings.BounceByMass] as Array<ResourceId>;
            // asteroids
            case 29: return [Rez.Strings.ValueOn, Rez.Strings.ValueOff] as Array<ResourceId>;
            // astHits
            case 30: return [Rez.Strings.AstHitsPassThrough, Rez.Strings.AstHitsBounce, Rez.Strings.AstHitsSplit] as Array<ResourceId>;
            // difficulty
            case 31: return [Rez.Strings.DifficultyMoreRocks, Rez.Strings.DifficultyMoreAndFaster] as Array<ResourceId>;
            // drag
            case 32: return [Rez.Strings.DragNone, Rez.Strings.DragLight, Rez.Strings.DragArcade] as Array<ResourceId>;
            default: return [] as Array<ResourceId>;
        }
    }

}
