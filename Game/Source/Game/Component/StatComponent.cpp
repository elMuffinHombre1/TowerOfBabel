#include "StatComponent.h"


UStatComponent::UStatComponent()
{
	// Allows TickComponent if needed
	PrimaryComponentTick.bCanEverTick = false;


	// Default stats

	MaxHealth = 100.0f;
	MaxMana = 100.0f;
	MaxStamina = 100.0f;

	// Default combat stats
	Strength = 10.0f;
	Dexterity = 10.0f;
	Intelligence = 10.0f;
	Constitution = 10.0f;
	Charisma = 10.0f;
}


void UStatComponent::BeginPlay()
{
	Super::BeginPlay();

	// Runs when game starts
}
//Getters and Setters

//MaxHP
float UStatComponent::GetMaxHealth() const
{
	return MaxHealth;
}

float UStatComponent::SetMaxHealth(float NewMaxHealth)
{
	MaxHealth = NewMaxHealth;
	return MaxHealth;
}


//maxMana
float UStatComponent::GetMaxMana() const
{
	return MaxMana;
}

float UStatComponent::SetMaxMana(float NewMaxMana)
{
	MaxMana = NewMaxMana;
	return MaxMana;
}

//MaxStamina
float UStatComponent::GetMaxStamina() const
{
	return MaxStamina;
}

float UStatComponent::SetMaxStamina(float NewMaxStamina)
{
	MaxStamina = NewMaxStamina;
	return MaxStamina;
}		

//Combat Stats

//Strength
float UStatComponent::GetStrength() const
{
	return Strength;
}

float UStatComponent::SetStrength(float NewStrength)
{
	Strength = NewStrength;
	return Strength;
}

//Dexterity
float UStatComponent::GetDexterity() const
{
	return Dexterity;
}

float UStatComponent::SetDexterity(float NewDexterity)
{
	Dexterity = NewDexterity;
	return Dexterity;
}

//Intelligence
float UStatComponent::GetIntelligence() const
{
	return Intelligence;
}

float UStatComponent::SetIntelligence(float NewIntelligence)
{
	Intelligence = NewIntelligence;
	return Intelligence;
}

//Constitution
float UStatComponent::SetConstitution(float NewConstitution)
{
	Constitution = NewConstitution;
	return Constitution;
}

float UStatComponent::GetConstitution() const
{
	return Constitution;
}

//Charisma
float UStatComponent::SetCharisma(float NewCharisma)
{
	Charisma = NewCharisma;
	return Charisma;
}

float UStatComponent::GetCharisma() const
{
	return Charisma;
}
