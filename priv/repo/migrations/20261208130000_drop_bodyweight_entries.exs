defmodule Sturdy.Repo.Migrations.DropBodyweightEntries do
  use Ecto.Migration

  # Bodyweight tracking was removed from Sturdy. Rolling this back brings the
  # table back empty: the entries it held are gone once this has run.
  def up do
    drop table(:bodyweight_entries)
  end

  def down do
    create table(:bodyweight_entries) do
      add :measured_on, :date, null: false
      add :weight_lb, :decimal, precision: 5, scale: 1, null: false
      timestamps(type: :utc_datetime)
    end

    create unique_index(:bodyweight_entries, [:measured_on])
  end
end
