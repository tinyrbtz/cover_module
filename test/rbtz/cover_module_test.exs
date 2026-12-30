defmodule Rbtz.CoverModuleTest do
  use ExUnit.Case, async: true

  test "module is loaded and exposes the Mix test_coverage entry point" do
    assert Code.ensure_loaded?(Rbtz.CoverModule)
    assert function_exported?(Rbtz.CoverModule, :start, 2)
  end

  # A separate VM, because starting :cover here would stop the one measuring this suite.
  @tag :tmp_dir
  test "start/2 instruments every module except the ignored ones", %{tmp_dir: tmp_dir} do
    source = Path.join(tmp_dir, "modules.ex")

    File.write!(source, """
    defmodule Demo.Kept, do: def(run, do: :ok)
    defmodule Demo.Ignored, do: def(run, do: :ok)
    defmodule Demo.Generated.Page, do: def(run, do: :ok)
    """)

    script = """
    {:ok, _, _} = Kernel.ParallelCompiler.compile_to_path([#{inspect(source)}], #{inspect(tmp_dir)}, return_diagnostics: true)
    Rbtz.CoverModule.start(#{inspect(tmp_dir)}, ignore_modules: [Demo.Ignored, ~r/^Demo\\.Generated\\./])
    IO.puts("instrumented: " <> inspect(Enum.sort(:cover.modules())))
    """

    {output, 0} =
      System.cmd("mix", ["run", "--no-start", "--no-compile", "-e", script],
        env: [{"MIX_ENV", "test"}],
        stderr_to_stdout: true
      )

    assert output =~ "instrumented: [Demo.Kept]"
  end

  @tag :tmp_dir
  test "writes pages for modules with uncovered lines, and removes a covered module's old one",
       %{tmp_dir: tmp_dir} do
    source = Path.join(tmp_dir, "modules.ex")
    output = Path.join(tmp_dir, "cover")

    File.write!(source, """
    defmodule Demo.Covered do
      def run, do: :ok
    end

    defmodule Demo.Uncovered do
      def run, do: :ok
    end
    """)

    File.mkdir_p!(output)
    output |> Path.join("Elixir.Demo.Covered.html") |> File.write!("from an earlier run")

    script = """
    {:ok, _, _} = Kernel.ParallelCompiler.compile_to_path([#{inspect(source)}], #{inspect(tmp_dir)}, return_diagnostics: true)
    report = Rbtz.CoverModule.start(#{inspect(tmp_dir)}, output: #{inspect(output)}, summary: [threshold: 0])
    apply(Demo.Covered, :run, [])
    report.()
    """

    {printed, 0} =
      System.cmd("mix", ["run", "--no-start", "--no-compile", "-e", script],
        env: [{"MIX_ENV", "test"}],
        stderr_to_stdout: true
      )

    assert printed =~ "0.00% | Demo.Uncovered"
    assert printed =~ "50.00% | Total"
    refute printed =~ "Demo.Covered"
    assert File.ls!(output) == ["Elixir.Demo.Uncovered.html"]
    assert output |> Path.join("Elixir.Demo.Uncovered.html") |> File.read!() =~ ~s(class="miss")
  end

  test "with_silenced_io/1 swaps the group leader for the callback and restores it after" do
    original_group_leader = Process.group_leader()

    captured =
      Rbtz.CoverModule.with_silenced_io(fn ->
        IO.write("this should not appear")
        Process.group_leader()
      end)

    refute captured == original_group_leader
    assert Process.group_leader() == original_group_leader
  end
end
