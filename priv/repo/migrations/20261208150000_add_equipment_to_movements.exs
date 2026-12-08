defmodule Sturdy.Repo.Migrations.AddEquipmentToMovements do
  use Ecto.Migration

  # A movement is now told apart by its name and its equipment together, so
  # "Chest Press" can exist once per kind of equipment and once with none.
  def change do
    alter table(:movements) do
      add :equipment, :string
    end

    drop unique_index(:movements, ["lower(name)"], name: :movements_name_index)

    create unique_index(:movements, ["lower(name)", "lower(coalesce(equipment, ''))"],
             name: :movements_name_equipment_index
           )
  end
end
