class CreateAlumnusRoles < ActiveRecord::Migration[4.2]
  def change
    # NO-OP
    #
    # Originally created an Alumnus role for every person whose roles in a group had all been
    # deleted, and removed the "Ehemalige" people filters. This one-off data migration has been
    # applied to all existing data. It is no longer compatible with the current roles schema,
    # so we just remove it.
  end
end
