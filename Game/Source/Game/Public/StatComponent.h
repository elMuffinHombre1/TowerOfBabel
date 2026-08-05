// Fill out your copyright notice in the Description page of Project Settings.

#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "StatComponent.generated.h"


UCLASS(ClassGroup = (Custom), meta = (BlueprintSpawnableComponent))
class GAME_API UStatComponent : public UActorComponent
{
	GENERATED_BODY()

public:

	// Constructor
	UStatComponent();


protected:

	// Runs when the game starts
	virtual void BeginPlay() override;


private:

	// Character stats

	UPROPERTY(EditAnywhere, Category = "Stats")
	float MaxHealth;

	UPROPERTY(EditAnywhere, Category = "Stats")
	float Health;

	UPROPERTY(EditAnywhere, Category = "Stats")
	float MaxMana;

	UPROPERTY(EditAnywhere, Category = "Stats")
	float Mana;


public:

	// Damage and healing

	void TakeDamage(float Amount);

	void Heal(float Amount);


	// Getters

	float GetHealth() const;

	float GetMana() const;

	float GetMaxHealth() const;

	float GetMaxMana() const;
};
