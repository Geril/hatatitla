# Used by "mix format"
[
  line_length: 120,
  inputs: ["{mix,.formatter}.exs", "{config,lib,test}/**/*.{ex,exs}"],
  plugins: [Absinthe.Formatter, Spark.Formatter],
  import_deps: [
    :ash_authentication,
    :ash_authentication_phoenix,
    :ash_graphql,
    :absinthe,
    :ash_postgres,
    :ash,
    :reactor
  ]
]
