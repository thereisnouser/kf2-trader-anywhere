// Невидимый личный торговец: штатная подсказка и удержание E для автозакупки.
class TA_UseTrigger extends KFTraderTrigger;

var KFPlayerController OwnerController;
var repnotify Pawn TrackedPawn;
var bool bLastTraderPhase;
var bool bRemoteTouchMissing;
var float NextTouchRepairTime;

replication
{
    if (Role == ROLE_Authority && bNetDirty)
        TrackedPawn;
}

simulated event PostBeginPlay()
{
    Super.PostBeginPlay();
    SetTimer(0.10, true, nameof(FollowPawn));
}

function InitFor(KFPlayerController KFPC)
{
    OwnerController = KFPC;
    TrackedPawn = KFPC.Pawn;
    bForceNetUpdate = true;

    SetCollision(true, false);
    SetLocation(TrackedPawn.Location);
    bLastTraderPhase = IsTraderPhase();

    // Нужна первая подсказка сразу после создания триггера.
    class'KFPlayerController'.static.UpdateInteractionMessages(TrackedPawn);
}

simulated function bool IsTraderPhase()
{
    local KFGameReplicationInfo KFGRI;

    KFGRI = KFGameReplicationInfo(WorldInfo.GRI);
    return KFGRI != None && KFGRI.bTradersEnabled && KFGRI.bTraderIsOpen;
}

simulated function FollowPawn()
{
    local bool bTrading;
    local bool bMoved;
    local bool bTouching;

    if (TrackedPawn == None)
    {
        return;
    }

    if (Role == ROLE_Authority
        && (OwnerController == None || TrackedPawn.bDeleteMe
            || OwnerController.Pawn != TrackedPawn || !TrackedPawn.IsAliveAndWell()))
    {
        Destroy();
        return;
    }

    // Native use lookup depends on Pawn.TouchingActors, not just distance.
    bMoved = SetLocation(TrackedPawn.Location);
    bTrading = IsTraderPhase();

    if (bTrading)
    {
        bTouching = HasPawnContact();
        if (!bTouching)
        {
            if (!bRemoteTouchMissing)
            {
                `Log("TraderAnywhere: remote contact lost" @ Role @ TrackedPawn
                    @ "collision" @ bCollideActors @ "move" @ bMoved
                    @ "distance" @ VSize(Location - TrackedPawn.Location));
                bRemoteTouchMissing = true;
            }

            // Rebuild the native overlap only when contact is missing.
            // Limit unsuccessful retries to once per second.
            if (WorldInfo.TimeSeconds >= NextTouchRepairTime)
            {
                NextTouchRepairTime = WorldInfo.TimeSeconds + 1.0;
                SetCollision(false, false);
                SetLocation(TrackedPawn.Location);
                SetCollision(true, false);
                bTouching = HasPawnContact();
            }
        }

        if (bTouching && bRemoteTouchMissing)
        {
            bRemoteTouchMissing = false;
            `Log("TraderAnywhere: remote contact restored" @ Role @ TrackedPawn);
            if (Role == ROLE_Authority)
            {
                class'KFPlayerController'.static.UpdateInteractionMessages(TrackedPawn);
            }
        }
    }
    else
    {
        bRemoteTouchMissing = false;
        NextTouchRepairTime = 0.0;
    }

    if (bTrading != bLastTraderPhase)
    {
        bLastTraderPhase = bTrading;
        `Log("TraderAnywhere: remote phase" @ Role @ TrackedPawn @ bTrading);
        if (Role == ROLE_Authority)
        {
            class'KFPlayerController'.static.UpdateInteractionMessages(TrackedPawn);
        }
    }
}

simulated function bool HasPawnContact()
{
    local TA_UseTrigger OtherTrigger;

    if (TrackedPawn != None)
    {
        foreach TrackedPawn.TouchingActors(class'TA_UseTrigger', OtherTrigger)
        {
            if (OtherTrigger == Self)
            {
                return true;
            }
        }
    }

    return false;
}

simulated function bool GetIsUsable(Pawn User)
{
    if (User == None || TrackedPawn == None || User != TrackedPawn
        || !User.IsAliveAndWell())
    {
        return false;
    }

    if (Role == ROLE_Authority && User.Controller != OwnerController)
    {
        return false;
    }

    return IsTraderPhase();
}

function int GetInteractionIndex(Pawn User)
{
    local Actor A;
    local KFInterface_Usable Usable;

    // Если рядом есть обычный доступный объект, не перехватываем E.
    foreach User.TouchingActors(class'Actor', A)
    {
        if (A == Self)
        {
            continue;
        }

        Usable = KFInterface_Usable(A);
        if (Usable != None && Usable.GetIsUsable(User))
        {
            return IMT_None;
        }
    }

    // Нативный текст, иконка E и подсказка удержания для автозакупки.
    return IMT_UseTrader;
}

simulated event Touch(Actor Other, PrimitiveComponent OtherComp,
    vector HitLocation, vector HitNormal)
{
    // Не вызываем KFTraderTrigger.Touch: он проигрывает реплики при подходе.
    if (Role == ROLE_Authority && Other == TrackedPawn)
    {
        class'KFPlayerController'.static.UpdateInteractionMessages(Other);
    }
}

simulated event UnTouch(Actor Other)
{
    if (Role == ROLE_Authority && Other == TrackedPawn)
    {
        class'KFPlayerController'.static.UpdateInteractionMessages(Other);
    }
}

function bool UsedBy(Pawn User)
{
    if (!GetIsUsable(User))
    {
        return false;
    }

    OwnerController.OpenTraderMenu();
    return true;
}

defaultproperties
{
    Begin Object Name=CollisionCylinder LegacyClassName=Trigger_TriggerCylinderComponent_Class
        CollisionRadius=+00256.000000
        CollisionHeight=+00256.000000
        BlockZeroExtent=false
    End Object

    bCollideActors=true
    bBlockActors=false
    bProjTarget=false
    bHidden=true
    bNoDelete=false
    bOpened=true
    bEnabled=true
    bAlwaysRelevant=false
    bOnlyRelevantToOwner=true
    RemoteRole=ROLE_SimulatedProxy
}
