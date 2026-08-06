#include "CombatComponent.h"
#include "StatComponent.h"


UCombatComponent::UCombatComponent()
{
	PrimaryComponentTick.bCanEverTick = false;
}


void UCombatComponent::DealDamage(AActor* Target, float DamageAmount)
{
	if (!Target)
	{
		return;
	}

	UStatComponent* TargetStats =
		Target->FindComponentByClass<UStatComponent>();

	if (TargetStats)
	{
		TargetStats->TakeDamage(DamageAmount);
	}
}


void UCombatComponent::HealTarget(AActor* Target, float HealAmount)
{
	if (!Target)
	{
		return;
	}

	UStatComponent* TargetStats =
		Target->FindComponentByClass<UStatComponent>();

	if (TargetStats)
	{
		TargetStats->Heal(HealAmount);
	}
}
