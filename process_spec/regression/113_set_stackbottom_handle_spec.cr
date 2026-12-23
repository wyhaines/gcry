require "../../src/gcry"
require "spec"

# Crystal 1.23's `Fiber::ExecutionContext::ThreadPool#resume` (crystal-lang
# #17401) calls `GC.set_stackbottom(thread.gc_thread_handler, bottom)`, the
# handle form `gc/boehm.cr` defines. gcry, like `gc/none.cr`, defined only the
# `Thread` form, so every `-Dgc_none` program built against that stdlib failed
# to compile ("expected argument #1 to 'GC.set_stackbottom' to be Thread, not
# Pointer(Void)"). The calls below are the stdlib's, so this file stops
# compiling again if the handle form goes away.
{% unless flag?(:without_mt) %}
  describe "GC.set_stackbottom with a GC thread handle" do
    it "is null for every thread under gcry, so the handle stdlib passes always means the calling thread" do
      Thread.current.gc_thread_handler.null?.should be_true
      other = Thread.new { }
      other.join
      other.gc_thread_handler.null?.should be_true
    end

    it "records the calling thread's bottom for a null handle and ignores a handle gcry never issued" do
      heap = Gcry.default_heap
      real = Fiber.current.@stack.bottom
      wrong = Pointer(Void).new(real.address - 4096)
      begin
        GC.set_stackbottom(Thread.current.gc_thread_handler, wrong)
        after_null = heap.stack_bottom

        GC.set_stackbottom(Pointer(Void).new(0x1000_u64), real)
        after_foreign = heap.stack_bottom

        after_null.should eq(wrong)
        after_foreign.should eq(wrong)
      ensure
        GC.set_stackbottom(Thread.current.gc_thread_handler, real)
      end
      heap.stack_bottom.should eq(real)
    end
  end
{% end %}
