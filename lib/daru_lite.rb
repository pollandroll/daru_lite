module DaruLite
  MISSING_VALUES = [nil, Float::NAN].freeze

  @lazy_update = false

  SPLIT_TOKEN = ','.freeze

  @error_stream = $stderr

  class << self
    # A variable which will set whether Vector metadata is updated immediately or lazily.
    # Call the #update method every time a values are set or removed in order to update
    # metadata like positions of missing values.
    attr_accessor :lazy_update, :error_stream

    def create_has_library(library)
      lib_underscore = library.to_s.tr('-', '_')
      define_singleton_method(:"has_#{lib_underscore}?") do
        cv = "@@#{lib_underscore}"
        unless class_variable_defined? cv
          begin
            require library.to_s
            class_variable_set(cv, true)
          rescue LoadError
            # simplecov:disable
            class_variable_set(cv, false)
            # simplecov:enable
          end
        end
        class_variable_get(cv)
      end
    end

    # True for Float::NAN (and any other value that responds to #nan? with true)
    def nan?(value)
      value.respond_to?(:nan?) && value.nan?
    end

    # True for the values in MISSING_VALUES: nil and NaN
    def missing?(value)
      value.nil? || nan?(value)
    end

    def error(msg)
      error_stream&.puts msg
    end

    # Emits a warning of the :deprecated category, attributed to the caller of the deprecated method.
    # A helper that calls this on behalf of a deprecated method passes uplevel: 3.
    def deprecation_warning(message, uplevel: 2)
      warn "[DaruLite] DEPRECATION: #{message}", uplevel: uplevel, category: :deprecated
    end
  end
end

autoload :CSV, 'csv'
require 'matrix'

require 'date'
require 'json'

require 'daru_lite/version'

require 'open-uri'

require 'daru_lite/index/index'
require 'daru_lite/index/multi_index'
require 'daru_lite/index/categorical_index'

require 'daru_lite/helpers/array'
require 'daru_lite/configuration'
require 'daru_lite/vector'
require 'daru_lite/dataframe'
require 'daru_lite/formatters/table'
require 'daru_lite/exceptions'

require 'daru_lite/monkeys/array'
require 'daru_lite/monkeys/hash'
require 'daru_lite/monkeys/matrix'
require 'daru_lite/monkeys/range'

require 'daru_lite/core/group_by'
require 'daru_lite/core/query'
require 'daru_lite/core/merge'
