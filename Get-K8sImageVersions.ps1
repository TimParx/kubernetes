kubectl get deployments --all-namespaces -o json | ConvertFrom-Json | ForEach-Object {
    foreach ($item in $_.items) {
        $namespace = $item.metadata.namespace
        $name = $item.metadata.name
        foreach ($container in $item.spec.template.spec.containers) {
            "$namespace,$name,$($container.image)"
        }
    }
}