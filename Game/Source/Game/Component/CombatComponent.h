// Fill out your copyright notice in the Description page of Project Settings.

#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "CombatComponent.generated.h"

/**
* Combat Component handles combat-related functionality for the actor it is attached to. It manages attack, defense, and other combat mechanics.
*/
UCLASS(ClassGroup = (Custom), meta = (BlueprintSpawnableComponent))
class GAME_API UCombatComponent : public UActorComponent
{
	GENERATED_BODY()

public:

	UCombatComponent();

	// Deal damage to another actor
	UFUNCTION(BlueprintCallable, Category = "Combat")
	void DealDamage(AActor* Target, float DamageAmount);

	// Heal another actor
	UFUNCTION(BlueprintCallable, Category = "Combat")
	void HealTarget(AActor* Target, float HealAmount);
};
     