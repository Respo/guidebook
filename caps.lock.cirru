
{} (:schema-version |1)
  :modules $ {}
    |Respo/alerts.calcit $ {} (:commit |4ea54e809a9edea69cf1f3a44a14c3f2045c228f)
      :ref-kind :tag
      :reference |0.15.4
      :repository |Respo/alerts.calcit
      :dependencies $ {} (|Respo/respo-ui.calcit |0.22.0)
        |Respo/respo.calcit |0.25.0
        |calcit-lang/js-ffi |0.2.59
    |Respo/reel.calcit $ {} (:commit |8efe0acf08abcdb184f8a4df8030f3ade13e4682)
      :ref-kind :tag
      :reference |0.12.5
      :repository |Respo/reel.calcit
      :dependencies $ {} (|Respo/respo.calcit |0.25.0)
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-markdown.calcit $ {} (:commit |0e6a2e7bde9013350a35fd922156049ded748be7)
      :ref-kind :tag
      :reference |0.9.35
      :repository |Respo/respo-markdown.calcit
      :dependencies $ {} (|Respo/respo-ui.calcit |0.22.0)
        |Respo/respo.calcit |0.25.0
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-router.calcit $ {} (:commit |cbc607870752f0625914055b886a3936908e4f92)
      :ref-kind :tag
      :reference |0.13.3
      :repository |Respo/respo-router.calcit
      :dependencies $ {} (|Respo/respo.calcit |0.25.0)
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo-ui.calcit $ {} (:commit |1edf3d6ba84bd55ea926906b6e946fa125050ab1)
      :ref-kind :tag
      :reference |0.22.0
      :repository |Respo/respo-ui.calcit
      :dependencies $ {} (|Respo/respo-router.calcit |0.13.3)
        |Respo/respo.calcit |0.25.0
        |calcit-lang/js-ffi |0.2.59
    |Respo/respo.calcit $ {} (:commit |02a95a5ac37844c01ce6055387ced83eb5758f68)
      :ref-kind :tag
      :reference |0.25.0
      :repository |Respo/respo.calcit
      :dependencies $ {} $ |calcit-lang/js-ffi |0.2.59
    |calcit-lang/docs-workflow $ {} (:commit |c52e4eaccb0cc1166ed325d3cadba37c0095d64f)
      :ref-kind :tag
      :reference |0.3.2
      :repository |calcit-lang/docs-workflow
      :dependencies $ {} (|Respo/alerts.calcit |0.15.4)
        |Respo/reel.calcit |0.12.5
        |Respo/respo-markdown.calcit |0.9.35
        |Respo/respo-router.calcit |0.13.3
        |Respo/respo-ui.calcit |0.22.0
        |Respo/respo.calcit |0.25.0
        |calcit-lang/js-ffi |0.2.59
    |calcit-lang/js-ffi $ {} (:commit |b51b44bbd8c320181953c46af0f351b81ff14390)
      :ref-kind :tag
      :reference |0.2.59
      :repository |calcit-lang/js-ffi
      :dependencies $ {}
