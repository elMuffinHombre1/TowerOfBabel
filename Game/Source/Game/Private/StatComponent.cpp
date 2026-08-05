#include "StatComponent.h"


UStatComponent::UStatComponent()
{
	// Allows TickComponent if needed
	PrimaryComponentTick.bCanEverTick = false;


	// Default stats

	MaxHealth = 100.0f;
	Health = MaxHealth;

	MaxMana = 50.0f;
	Mana = MaxMana;
}


void UStatComponent::BeginPlay()
{
	Super::BeginPlay();

	// Runs when game starts
}


// Reduce health

void UStatComponent::TakeDamage(float Amount)
{
	Health -= Amount;

	if (Health < 0)
	{
		Health = 0;
	}
}


// Restore health

void UStatComponent::Heal(float Amount)
{
	Health += Amount;

	if (Health > MaxHealth)
	{
		Health = MaxHealth;
	}
}


// Get current health

float UStatComponent::GetHealth() const
{
	return Health;
}


// Get current mana

float UStatComponent::GetMana() const
{
	return Mana;
}


// Get max health

float UStatComponent::GetMaxHealth() const
{
	return MaxHealth;
}


// Get max mana

float UStatComponent::GetMaxMana() const
{
	return MaxMana;
}
