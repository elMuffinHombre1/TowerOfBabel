// Fill out your copyright notice in the Description page of Project Settings.

#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "StatComponent.generated.h"

/**
	This class holds the maximum values for health, mana, and stamina, as well as the combat stats. It is designed as a database for character stats not to be changed during gameplay.
	The component can be attached to any actor that requires these stats, providing a centralized location for managing character attributes.
*/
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

	//Health
	UPROPERTY(EditAnywhere, Category = "Stats")
	float MaxHealth;

	//Mana 
	UPROPERTY(EditAnywhere, Category = "Stats")
	float MaxMana;
	
	//Stamina
	UPROPERTY(EditAnywhere, Category = "Stats")
	float MaxStamina;

	//Combat Stats

	//Strength
	UPROPERTY(EditAnywhere, Category = "Stats")
	float Strength;

	//Dexterity
	UPROPERTY(EditAnywhere, Category = "Stats")
	float Dexterity;

	//Intelligence
	UPROPERTY(EditAnywhere, Category = "Stats")
	float Intelligence;

	//Constitution
	UPROPERTY(EditAnywhere, Category = "Stats")
	float Constitution;

	//Charisma
	UPROPERTY(EditAnywhere, Category = "Stats")
	float Charisma;


public:
	// Setters
	float SetMaxHealth(float NewMaxHealth);

	float SetMaxMana(float NewMaxMana);

	float SetMaxStamina(float NewMaxStamina);

	float SetStrength(float NewStrength);

	float SetDexterity(float NewDexterity);

	float SetIntelligence(float NewIntelligence);

	float SetConstitution(float NewConstitution);

	float SetCharisma(float NewCharisma);

	// Getters

	float GetMaxHealth() const;

	float GetMaxMana() const;

	float GetMaxStamina() const;

	float GetStrength() const;

	float GetDexterity() const;

	float GetIntelligence() const;

	float GetConstitution() const;

	float GetCharisma() const;

};
