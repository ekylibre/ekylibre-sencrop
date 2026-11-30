module Sencrop
  class Engine < ::Rails::Engine
    initializer :sencrop_i18n do |app|
      app.config.i18n.load_path += Dir[Sencrop::Engine.root.join('config', 'locales', '**', '*.yml')]
    end

    # Integration hooks: after initialization, the integration and jobs being
    # autoloaded (Zeitwerk) constants that initializers must not reference
    config.after_initialize do
      Sencrop::SencropIntegration.on_check_success do
        SencropFirstRunJob.perform_later
      end

      Sencrop::SencropIntegration.run every: :hour do
        last_sencrop_import = Preference.find_by(name: 'last_sencrop_import')
        sencrop_import_running = Preference.find_by(name: 'sencrop_import_running')
        if last_sencrop_import&.value && !sencrop_import_running&.value
          last_imported_at = last_sencrop_import.value
          SencropFetchUpdateCreateJob.perform_now(last_imported_at)
        end
      end
    end
  end
end
