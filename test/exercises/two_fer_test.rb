require "test_helper"

class TwoFerTest < AnalyzerTest
  def setup
    @exercise_slug = 'two-fer'
  end

  # Runs every two-fer solution in the smoke tests (tests/two-fer)
  # and checks the analysis matches its expected_analysis.json.
  def test_fixtures
    fixtures = Dir[File.expand_path("../../tests/two-fer/*/two_fer.rb", __dir__)]
    refute_empty fixtures

    fixtures.each do |solution_path|
      dir = File.dirname(solution_path)
      expected = JSON.parse(File.read(File.join(dir, "expected_analysis.json")))

      assert_equal expected, analysis_results(File.read(solution_path)), File.basename(dir)
    end
  end

  # ###
  # Test the module/class
  # ###
  def test_simple_class_passes
    # skip
    source = %q{
      class TwoFer
        def self.two_fer(name="you")
          "One for #{name}, one for me."
        end
      end
    }
    assert_equal "approve", analysis_results(source)["status"]
  end

  def test_simple_module_passes
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name="you")
          "One for #{name}, one for me."
        end
      end
    }
    assert_equal "approve", analysis_results(source)["status"]
  end

  def test_simple_module_with_bookkeeping_passes
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name="you")
          "One for #{name}, one for me."
        end
      end

      module Bookkeeping
        VERSION = 10
      end
    }
    assert_equal "approve", analysis_results(source)["status"]
  end

  def test_different_module_name_fails
    # skip
    source = %q{
      module SomethingElse
        def self.two_fer(name="you")
          "One for #{name}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.general.no_target_module"], results["comments"]
  end

  # ###
  # Test the method exists and is correctly structured
  # ###

  def test_different_method_value_fails
    # skip
    source = %q{
      module TwoFer
        def self.foobar(name="you")
          "One for #{name}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.general.no_target_method"], results["comments"]
  end

  def test_missing_param
    # skip
    source = %q(
      module TwoFer
        def self.two_fer
          "One for #{name}, one for me."
        end
      end
    )
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.missing_default_param"], results["comments"]
  end

  def test_missing_default_value_fails
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name)
          "One for #{name}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.missing_default_param"], results["comments"]
  end

  def test_splat_fails
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(*foos)
          "One for #{name}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal [{"comment" => "ruby.two-fer.splat_args", "params" => {"name_variable" => "foos"}}], results["comments"]
  end

  # ###
  # Now let's guard against string building
  # ###
  def test_for_string_concatenation
    # skip
    source = '
      class TwoFer
        def self.two_fer(name="you")
          "One for " + name + ", one for me."
        end
      end
    '
    results = analysis_results(source)
    assert_equal "approve", results["status"]
    assert_equal [{"comment" => "ruby.two-fer.string_concatenation", "params" => {"name_variable" => "name"}}], results["comments"]
  end

  def test_string_interpolation_passes
    source = %q{
      class TwoFer
        def self.two_fer(name="you")
          "One for #{name}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "approve", results["status"]
    assert_equal [{"comment" => "ruby.two-fer.string_interpolation", "params" => {"name_variable" => "name"}}], results["comments"]
  end

  def test_for_kernel_format
    # skip
    source = '
      class TwoFer
        def self.two_fer(name="you")
          format("One for %s, one for me.", name)
        end
      end
    '
    results = analysis_results(source)
    assert_equal "approve", results["status"]
    assert_equal [{"comment" => "ruby.two-fer.kernel_format", "params" => {"name_variable" => "name"}}], results["comments"]
  end

  def test_for_string_format
    # skip
    source = '
      class TwoFer
        def self.two_fer(name="you")
          "One for %s, one for me." % name
        end
      end
    '
    results = analysis_results(source)
    assert_equal "approve", results["status"]
    assert_equal [{"comment" => "ruby.two-fer.string_format", "params" => {"name_variable" => "name"}}], results["comments"]
  end

  def test_conditional_as_boolean
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name=nil)
          if name
            "One for you, one for me."
          else
            "One for #{name}, one for me."
          end
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.incorrect_default_param"], results["comments"]
  end

  def test_conditional_with_nil
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name=nil)
          if name == nil
            "One for you, one for me."
          else
            "One for #{name}, one for me."
          end
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.incorrect_default_param"], results["comments"]
  end

  def test_conditional_with_nil_reversed
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name=nil)
          if nil == name
            "One for you, one for me."
          else
            "One for #{name}, one for me."
          end
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.incorrect_default_param"], results["comments"]
  end

  def test_conditional_with_string
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name='dog')
          if name == 'dog'
            "One for you, one for me."
          else
            "One for #{name}, one for me."
          end
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.incorrect_default_param"], results["comments"]
  end

  def test_conditional_with_brackets
    # #skip
    source = %q{
      class TwoFer
        def self.two_fer(name="you")
          if name == 'you'
            "One for you, one for me."
          else
            "One for #{str}, one for me."
          end
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.incorrect_default_param"], results["comments"]
  end

  def test_interpolated_ternary
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name=nil)
          "One for #{name ? name : 'you'}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.incorrect_default_param"], results["comments"]
  end

  def test_unknown_solution
    # skip
    source = '
      module TwoFer
        def self.two_fer(name=nil)
          I.have.no.idea.what.this.is
        end
      end
    '
    results = analysis_results(source)
    assert_equal "refer_to_mentor", results["status"]
    assert_empty results["comments"]
  end

  ['
    class TwoFer
      def self.two_fer(name="you")
          "One for %s, one for me." % name
      end
    end
  ', '
      class TwoFer
      def self.two_fer(name="you")
          "One for %s, one for me." % name
      end
    end
  ', '
    class TwoFer
      def self.two_fer(name="you")
        "One for %s, one for me." % name
     end
    end
  ', '
    class TwoFer
     def self.two_fer(name="you")
     "One for %s, one for me." % name
     end
    end'].each.with_index do |source, idx|
    define_method "test_incorrect_indentation_#{idx}" do
      # skip
      results = analysis_results(source)
      assert_equal "disapprove", results["status"]
      assert_equal ["ruby.general.incorrect_indentation"], results["comments"]
    end
  end

  def test_explit_return
    # skip
    source = %q{
      class TwoFer
        def self.two_fer(name="you")
          return "One for #{name}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.general.explicit_return"], results["comments"]
  end

  def test_reassigned_param
    # skip
    source = %q{
      module TwoFer
        def self.two_fer(name=nil)
          name ||= "you"
          "One for #{name}, one for me."
        end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.reassigning_param"], results["comments"]
  end

  def test_reassigned_param_using_conditional
    # skip
    source = %q{
      class TwoFer
          def self.two_fer(name = nil)
             name = "you" if name.nil?

             "One for #{name}, one for me."
          end
      end
    }
    results = analysis_results(source)
    assert_equal "disapprove", results["status"]
    assert_equal ["ruby.two-fer.incorrect_default_param"], results["comments"]
  end
end

# Explicit return
# class TwoFer
#   def self.two_fer(name="you")
#     return "One for #{name}, one for me."
#   end
# end

# Use of premature return
# class TwoFer
#   class << self
#     def two_fer(name = "")
#       return "One for you, one for me." if name.empty?
#       "One for #{name}, one for me."
#     end
#   end
# end
